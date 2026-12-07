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
        public async Task VerifyEmailAsync(
            int userId,
            EmailVerificationRequest request,
            CancellationToken cancellationToken)
        {
            var email = request.Email.Trim().ToLowerInvariant();

            await using var transaction = await _context.Database
                .BeginTransactionAsync(cancellationToken);

            // KullanÄ±cÄ±yÄ± JWT'den gelen kimlik ile bul ve kilitle.
            var user = await GetLockedUserAsync(
                userId,
                cancellationToken);

            if (user == null)
                throw new AppException(404, "USER_NOT_FOUND");

            // BaÅŸka bir hesabÄ±n e-posta adresiyle
            // doÄŸrulama yapÄ±lmasÄ±nÄ± engelle.
            if (!string.Equals(
                    user.Email,
                    email,
                    StringComparison.OrdinalIgnoreCase))
            {
                throw new AppException(
                    403,
                    "EMAIL_MISMATCH");
            }

            // Daha Ã¶nce doÄŸrulanmÄ±ÅŸ hesap iÃ§in
            // iÅŸlemi baÅŸarÄ±lÄ± kabul et.
            if (user.EmailVerified)
            {
                await transaction.CommitAsync(cancellationToken);
                return;
            }

            var now = DateTime.UtcNow;

            if (user.EmailVerificationCodeHash == null ||
                !user.EmailVerificationCodeExpiresAtUtc.HasValue ||
                user.EmailVerificationCodeExpiresAtUtc.Value <= now ||
                user.EmailVerificationFailedAttempts >= 5)
            {
                throw new AppException(
                    400,
                    "EMAIL_VERIFICATION_CODE_INVALID");
            }

            var codeMatches = _otpHashService.Verify(
                OtpPurpose.EmailVerification,
                user.Id,
                email,
                request.Code,
                user.EmailVerificationCodeHash);

            if (!codeMatches)
            {
                user.EmailVerificationFailedAttempts++;

                if (user.EmailVerificationFailedAttempts >= 5)
                {
                    user.EmailVerificationCodeHash = null;
                    user.EmailVerificationCodeExpiresAtUtc = null;
                }

                user.UpdatedAtUtc = now;

                await _context.SaveChangesAsync(
                    cancellationToken);

                await transaction.CommitAsync(
                    cancellationToken);

                throw new AppException(
                    400,
                    "EMAIL_VERIFICATION_CODE_INVALID");
            }

            user.EmailVerified = true;
            user.EmailVerificationCodeHash = null;
            user.EmailVerificationCodeExpiresAtUtc = null;
            user.EmailVerificationFailedAttempts = 0;
            user.UpdatedAtUtc = now;

            await _context.SaveChangesAsync(
                cancellationToken);

            await transaction.CommitAsync(
                cancellationToken);
        }



        public async Task ResendVerificationAsync(
            int userId,
            ResendVerificationRequest request,
            CancellationToken cancellationToken)
        {
            var email = request.Email.Trim().ToLowerInvariant();

            string code;

            await using (var transaction = await _context.Database
                .BeginTransactionAsync(cancellationToken))
            {
                // VerifyEmailAsync ile aynÄ± kullanÄ±cÄ± kilidini kullan.
                var user = await GetLockedUserAsync(
                    userId,
                    cancellationToken);

                if (user == null)
                    throw new AppException(404, "USER_NOT_FOUND");

                if (!string.Equals(
                        user.Email,
                        email,
                        StringComparison.OrdinalIgnoreCase))
                {
                    throw new AppException(
                        403,
                        "EMAIL_MISMATCH");
                }

                // DoÄŸrulanmÄ±ÅŸ hesap iÃ§in yeni kod Ã¼retme.
                if (user.EmailVerified)
                {
                    await transaction.CommitAsync(
                        cancellationToken);

                    return;
                }

                _emailSender.EnsureConfigured();

                var now = DateTime.UtcNow;

                code = GenerateEmailVerificationCode();

                user.EmailVerificationCodeHash =
                    _otpHashService.Hash(OtpPurpose.EmailVerification, user.Id, email, code);

                user.EmailVerificationCodeExpiresAtUtc =
                    now.AddMinutes(15);

                user.EmailVerificationFailedAttempts = 0;
                user.UpdatedAtUtc = now;

                await _context.SaveChangesAsync(
                    cancellationToken);

                await transaction.CommitAsync(
                    cancellationToken);
            }

            // SMTP iÅŸlemi sÄ±rasÄ±nda veritabanÄ± kilidini tutma.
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
                throw new AppException(
                    503,
                    "EMAIL_DELIVERY_FAILED");
            }
        }


    }
}
