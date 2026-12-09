using DailyChessPuzzleApi.Services.Security;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Settings;
using DailyChessPuzzleApi.Exceptions;
using Google.Apis.Auth;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using Npgsql;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;

namespace DailyChessPuzzleApi.Services
{
    public partial class AuthService
    {
        public async Task<RegistrationResponse> RegisterAsync(
            RegisterRequest request,
            CancellationToken cancellationToken)
        {
            string username = request.Username.Trim();
            string firstName = request.FirstName.Trim();
            string lastName = request.LastName.Trim();
            string email = request.Email.Trim().ToLowerInvariant();

            if (username.Length < 3 || username.Length > 50)
                throw new AppException(400, "INVALID_USERNAME");

            bool usernameExists = await UsernameExistsAsync(
                username,
                cancellationToken);

            if (usernameExists)
                throw new AppException(
                    409,
                    "USERNAME_ALREADY_EXISTS");

            bool emailExists = await _context.Users
                .AnyAsync(
                    x => x.Email == email,
                    cancellationToken);

            if (emailExists)
                throw new AppException(
                    409,
                    "EMAIL_ALREADY_EXISTS");

            var user = new User
            {
                Username = username,
                FirstName = firstName,
                LastName = lastName,
                Email = email,

                CountryCode = null,
                CountryChangedAtUtc = null,

                EmailVerified = false,
                EmailVerificationCodeHash = null,
                EmailVerificationCodeExpiresAtUtc = null,
                EmailVerificationFailedAttempts = 0,

                CreatedAtUtc = DateTime.UtcNow
            };

            user.PasswordHash = _passwordHasher.HashPassword(
                user,
                request.Password);

            _emailSender.EnsureConfigured();

            await ConsumeRegistrationEmailQuotaAsync(
                email,
                cancellationToken);

            var now = DateTime.UtcNow;
            var code = GenerateEmailVerificationCode();

            var ticket = Convert.ToHexString(
                RandomNumberGenerator.GetBytes(32));

            var ticketHash = Convert.ToHexString(
                SHA256.HashData(
                    Encoding.UTF8.GetBytes(ticket)));

            await _context.PendingRegistrations
                .Where(x => x.ExpiresAtUtc <= now)
                .ExecuteDeleteAsync(cancellationToken);

            var pending = new PendingRegistration
            {
                Username = user.Username,
                FirstName = user.FirstName,
                LastName = user.LastName,
                Email = email,
                PasswordHash = user.PasswordHash!,
                TicketHash = ticketHash,
                CreatedAtUtc = now,
                ExpiresAtUtc = now.AddMinutes(30),
                CodeExpiresAtUtc = now.AddMinutes(15),
                LastCodeSentAtUtc = now,
                FailedAttempts = 0,
                ResendCount = 0
            };

            await using var transaction =
                await _context.Database.BeginTransactionAsync(
                    cancellationToken);

            _context.PendingRegistrations.Add(pending);

            await _context.SaveChangesAsync(cancellationToken);

            pending.CodeHash = _otpHashService.Hash(
                OtpPurpose.Registration,
                pending.Id,
                pending.Email,
                code);

            await _context.SaveChangesAsync(cancellationToken);
            await transaction.CommitAsync(cancellationToken);

            try
            {
                await _emailSender.SendVerificationCodeAsync(
                    email,
                    code,
                    cancellationToken);
            }
            catch (OperationCanceledException)
            {
                throw;
            }
            catch (Exception)
            {
                _logger.LogWarning(
                    "Registration verification email delivery failed.");

                throw new AppException(
                    503,
                    "EMAIL_DELIVERY_FAILED");
            }

            return new RegistrationResponse
            {
                Email = email,
                EmailVerificationRequired = true,
                VerificationTicket = ticket
            };
        }


    }
}
