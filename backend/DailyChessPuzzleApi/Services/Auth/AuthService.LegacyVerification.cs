using System.Text;
using System.Security.Cryptography;
using System.Security.Claims;
using System.IdentityModel.Tokens.Jwt;
using Npgsql;
using Microsoft.IdentityModel.Tokens;
using Microsoft.Extensions.Options;
using Google.Apis.Auth;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Settings;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Security;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services
{
    public partial class AuthService
    {
        private async Task<User> GetLegacyVerificationUserAsync(
            string email,
            string password,
            CancellationToken cancellationToken)
        {
            var normalizedEmail = email.Trim().ToLowerInvariant();

            var userId = await _context.Users
                .Where(x => x.Email == normalizedEmail)
                .Select(x => (int?)x.Id)
                .SingleOrDefaultAsync(cancellationToken);

            if (!userId.HasValue)
            {
                throw new AppException(
                    401,
                    "INVALID_CREDENTIALS");
            }

            var user = await GetLockedUserAsync(
                userId.Value,
                cancellationToken);

            if (user == null ||
                user.Email != normalizedEmail ||
                string.IsNullOrEmpty(user.PasswordHash))
            {
                throw new AppException(
                    401,
                    "INVALID_CREDENTIALS");
            }

            var passwordResult =
                _passwordHasher.VerifyHashedPassword(
                    user,
                    user.PasswordHash,
                    password);

            if (passwordResult == PasswordVerificationResult.Failed)
            {
                throw new AppException(
                    401,
                    "INVALID_CREDENTIALS");
            }

            if (user.EmailVerified)
            {
                throw new AppException(
                    409,
                    "EMAIL_ALREADY_VERIFIED");
            }

            return user;
        }

        public async Task RequestLegacyVerificationAsync(
            LegacyVerificationRequest request,
            CancellationToken cancellationToken)
        {
            await using var transaction =
                await _context.Database.BeginTransactionAsync(
                    cancellationToken);

            var user = await GetLegacyVerificationUserAsync(
                request.Email,
                request.Password,
                cancellationToken);

            var now = DateTime.UtcNow;

            if (user.LegacyVerificationLastSentAtUtc.HasValue &&
                user.LegacyVerificationLastSentAtUtc.Value
                    .AddSeconds(60) > now)
            {
                throw new AppException(
                    429,
                    "EMAIL_VERIFICATION_RESEND_COOLDOWN");
            }

            if (!user.LegacyVerificationWindowStartedAtUtc.HasValue ||
                user.LegacyVerificationWindowStartedAtUtc.Value
                    .AddHours(1) <= now)
            {
                user.LegacyVerificationWindowStartedAtUtc = now;
                user.LegacyVerificationSendCount = 0;
            }

            if (user.LegacyVerificationSendCount >= 5)
            {
                throw new AppException(
                    429,
                    "EMAIL_VERIFICATION_SEND_LIMIT_EXCEEDED");
            }

            _emailSender.EnsureConfigured();

            var code = GenerateEmailVerificationCode();

            user.LegacyVerificationSendCount++;
            user.LegacyVerificationLastSentAtUtc = now;

            user.EmailVerificationCodeHash =
                _otpHashService.Hash(
                    OtpPurpose.LegacyVerification,
                    user.Id,
                    user.Email,
                    code);

            user.EmailVerificationCodeExpiresAtUtc =
                now.AddMinutes(15);

            user.EmailVerificationFailedAttempts = 0;

            await _context.SaveChangesAsync(cancellationToken);
            await transaction.CommitAsync(cancellationToken);

            try
            {
                await _emailSender.SendVerificationCodeAsync(
                    user.Email,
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

        public async Task ConfirmLegacyVerificationAsync(
            LegacyVerificationConfirmRequest request,
            CancellationToken cancellationToken)
        {
            await using var transaction =
                await _context.Database.BeginTransactionAsync(
                    cancellationToken);

            var user = await GetLegacyVerificationUserAsync(
                request.Email,
                request.Password,
                cancellationToken);

            if (user.EmailVerificationFailedAttempts >= 5)
            {
                throw new AppException(
                    429,
                    "EMAIL_VERIFICATION_ATTEMPTS_EXCEEDED");
            }

            if (string.IsNullOrEmpty(
                    user.EmailVerificationCodeHash) ||
                !user.EmailVerificationCodeExpiresAtUtc.HasValue ||
                user.EmailVerificationCodeExpiresAtUtc.Value <=
                    DateTime.UtcNow)
            {
                throw new AppException(
                    400,
                    "EMAIL_VERIFICATION_CODE_EXPIRED");
            }

            var valid = _otpHashService.Verify(
                OtpPurpose.LegacyVerification,
                user.Id,
                user.Email,
                request.Code,
                user.EmailVerificationCodeHash);

            if (!valid)
            {
                user.EmailVerificationFailedAttempts++;

                if (user.EmailVerificationFailedAttempts >= 5)
                {
                    user.EmailVerificationCodeHash = null;
                }

                await _context.SaveChangesAsync(cancellationToken);
                await transaction.CommitAsync(cancellationToken);

                throw new AppException(
                    400,
                    "EMAIL_VERIFICATION_CODE_INVALID");
            }

            user.EmailVerified = true;

            user.TokenVersion++;

            var revokedAtUtc = DateTime.UtcNow;

            await _context.RefreshTokens
                .Where(x =>
                    x.UserId == user.Id &&
                    x.RevokedAtUtc == null)
                .ExecuteUpdateAsync(
                    setters => setters.SetProperty(
                        x => x.RevokedAtUtc,
                        revokedAtUtc),
                    cancellationToken);
            user.EmailVerificationCodeHash = null;
            user.EmailVerificationCodeExpiresAtUtc = null;
            user.EmailVerificationFailedAttempts = 0;

            await _context.SaveChangesAsync(cancellationToken);
            await transaction.CommitAsync(cancellationToken);
        }
    }
}