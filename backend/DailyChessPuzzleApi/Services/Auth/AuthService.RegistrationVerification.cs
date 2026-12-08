using System.Security.Claims;
using System.IdentityModel.Tokens.Jwt;
using Microsoft.IdentityModel.Tokens;
using Microsoft.Extensions.Options;
using Microsoft.AspNetCore.Identity;
using Google.Apis.Auth;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Settings;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Data;
using System.Security.Cryptography;
using System.Text;
using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Security;
using Microsoft.EntityFrameworkCore;
using Npgsql;

namespace DailyChessPuzzleApi.Services
{
    public partial class AuthService
    {
        private const int RegistrationMaxFailedAttempts = 5;
        private const int RegistrationMaxResends = 3;
        private const int RegistrationResendCooldownSeconds = 60;

        private static string HashRegistrationTicket(string ticket)
        {
            return Convert.ToHexString(
                SHA256.HashData(
                    Encoding.UTF8.GetBytes(ticket)));
        }

        private async Task<PendingRegistration> GetLockedPendingRegistrationAsync(
            string ticket,
            CancellationToken cancellationToken)
        {
            var hash = HashRegistrationTicket(ticket);

            var pending = await _context.PendingRegistrations
                .FromSqlInterpolated(
                    $"""
                    SELECT *
                    FROM "PendingRegistrations"
                    WHERE "TicketHash" = {hash}
                    FOR UPDATE
                    """)
                .SingleOrDefaultAsync(cancellationToken);

            if (pending == null ||
                pending.ExpiresAtUtc <= DateTime.UtcNow)
            {
                throw new AppException(
                    400,
                    "REGISTRATION_TICKET_INVALID_OR_EXPIRED");
            }

            return pending;
        }

        public async Task VerifyRegistrationAsync(
            RegistrationVerificationRequest request,
            CancellationToken cancellationToken)
        {
            await using var transaction =
                await _context.Database.BeginTransactionAsync(
                    cancellationToken);

            var pending =
                await GetLockedPendingRegistrationAsync(
                    request.VerificationTicket,
                    cancellationToken);

            if (pending.FailedAttempts >= RegistrationMaxFailedAttempts)
            {
                throw new AppException(
                    429,
                    "EMAIL_VERIFICATION_ATTEMPTS_EXCEEDED");
            }

            if (pending.CodeHash == null ||
                pending.CodeExpiresAtUtc <= DateTime.UtcNow)
            {
                throw new AppException(
                    400,
                    "EMAIL_VERIFICATION_CODE_EXPIRED");
            }

            var valid = _otpHashService.Verify(
                OtpPurpose.Registration,
                pending.Id,
                pending.Email,
                request.Code,
                pending.CodeHash);

            if (!valid)
            {
                pending.FailedAttempts++;

                if (pending.FailedAttempts >= RegistrationMaxFailedAttempts)
                {
                    pending.CodeHash = null;
                }

                await _context.SaveChangesAsync(cancellationToken);
                await transaction.CommitAsync(cancellationToken);

                throw new AppException(
                    400,
                    "EMAIL_VERIFICATION_CODE_INVALID");
            }

            if (await UsernameExistsAsync(
                pending.Username,
                cancellationToken))
            {
                throw new AppException(
                    409,
                    "USERNAME_ALREADY_EXISTS");
            }

            if (await _context.Users.AnyAsync(
                x => x.Email == pending.Email,
                cancellationToken))
            {
                throw new AppException(
                    409,
                    "EMAIL_ALREADY_EXISTS");
            }

            var user = new User
            {
                Username = pending.Username,
                FirstName = pending.FirstName,
                LastName = pending.LastName,
                Email = pending.Email,
                PasswordHash = pending.PasswordHash,
                EmailVerified = true,
                CreatedAtUtc = DateTime.UtcNow
            };

            _context.Users.Add(user);
            _context.PendingRegistrations.Remove(pending);

            try
            {
                await _context.SaveChangesAsync(cancellationToken);
                await transaction.CommitAsync(cancellationToken);
            }
            catch (DbUpdateException exception)
                when (exception.InnerException is PostgresException postgres &&
                      postgres.SqlState == PostgresErrorCodes.UniqueViolation)
            {
                if (postgres.ConstraintName == "IX_Users_Email")
                {
                    throw new AppException(
                        409,
                        "EMAIL_ALREADY_EXISTS");
                }

                if (postgres.ConstraintName == "IX_Users_Username" ||
                    postgres.ConstraintName == "IX_Users_NormalizedUsername")
                {
                    throw new AppException(
                        409,
                        "USERNAME_ALREADY_EXISTS");
                }

                throw;
            }
        }

        public async Task ResendRegistrationVerificationAsync(
            RegistrationResendRequest request,
            CancellationToken cancellationToken)
        {
            _emailSender.EnsureConfigured();


            await using var transaction =
                await _context.Database.BeginTransactionAsync(
                    cancellationToken);

            var pending =
                await GetLockedPendingRegistrationAsync(
                    request.VerificationTicket,
                    cancellationToken);

            var now = DateTime.UtcNow;

            if (pending.ResendCount >= RegistrationMaxResends)
            {
                throw new AppException(
                    429,
                    "EMAIL_VERIFICATION_RESEND_LIMIT");
            }

            if (pending.LastCodeSentAtUtc.AddSeconds(
                RegistrationResendCooldownSeconds) > now)
            {
                throw new AppException(
                    429,
                    "EMAIL_VERIFICATION_RESEND_COOLDOWN");
            }

            await ConsumeRegistrationEmailQuotaAsync(
                pending.Email,
                cancellationToken);

            var code = GenerateEmailVerificationCode();

            pending.CodeHash = _otpHashService.Hash(
                OtpPurpose.Registration,
                pending.Id,
                pending.Email,
                code);

            var codeExpiry = now.AddMinutes(15);

            pending.CodeExpiresAtUtc =
                codeExpiry < pending.ExpiresAtUtc
                    ? codeExpiry
                    : pending.ExpiresAtUtc;

            pending.LastCodeSentAtUtc = now;
            pending.FailedAttempts = 0;
            pending.ResendCount++;

            await _context.SaveChangesAsync(cancellationToken);
            await transaction.CommitAsync(cancellationToken);

            try
            {
                await _emailSender.SendVerificationCodeAsync(
                    pending.Email,
                    code,
                    cancellationToken);
            }
            catch (OperationCanceledException)
            {
                throw;
            }
            catch (Exception)
            {
                throw new AppException(
                    503,
                    "EMAIL_DELIVERY_FAILED");
            }
        }
    }
}