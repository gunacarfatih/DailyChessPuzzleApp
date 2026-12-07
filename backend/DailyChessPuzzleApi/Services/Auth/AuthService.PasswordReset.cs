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
        public async Task RequestPasswordResetAsync(
            PasswordResetCodeRequest request,
            CancellationToken cancellationToken)
        {
            var email = request.Email.Trim().ToLowerInvariant();

            string code;

            await using (var transaction = await _context.Database
                .BeginTransactionAsync(cancellationToken))
            {
                var userId = await _context.Users
                    .AsNoTracking()
                    .Where(candidate => candidate.Email == email)
                    .Select(candidate => (int?)candidate.Id)
                    .SingleOrDefaultAsync(cancellationToken);

                if (!userId.HasValue)
                    return;

                var user = await GetLockedUserAsync(
                    userId.Value,
                    cancellationToken);

                if (user == null ||
                    user.Email != email ||
                    string.IsNullOrWhiteSpace(user.PasswordHash))
                {
                    return;
                }

                _emailSender.EnsureConfigured();

                var now = DateTime.UtcNow;

                code = GenerateEmailVerificationCode();

                user.PasswordResetCodeHash =
                    HashEmailVerificationCode(email, code);

                user.PasswordResetCodeExpiresAtUtc =
                    now.AddMinutes(15);

                user.PasswordResetFailedAttempts = 0;
                user.UpdatedAtUtc = now;

                await _context.SaveChangesAsync(
                    cancellationToken);

                await transaction.CommitAsync(
                    cancellationToken);
            }

            // SMTP gönderimi transaction dışında yapılır.
            try
            {
                await _emailSender.SendPasswordResetCodeAsync(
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



        public async Task ResetPasswordAsync(
            ResetPasswordRequest request,
            CancellationToken cancellationToken)
        {
            var email = request.Email.Trim().ToLowerInvariant();

            await using var transaction = await _context.Database
                .BeginTransactionAsync(cancellationToken);

            var userId = await _context.Users
                .AsNoTracking()
                .Where(candidate => candidate.Email == email)
                .Select(candidate => (int?)candidate.Id)
                .SingleOrDefaultAsync(cancellationToken);

            if (!userId.HasValue)
            {
                throw new AppException(
                    400,
                    "PASSWORD_RESET_CODE_INVALID");
            }

            var user = await GetLockedUserAsync(
                userId.Value,
                cancellationToken);

            if (user == null ||
                user.Email != email ||
                string.IsNullOrWhiteSpace(user.PasswordHash))
            {
                throw new AppException(
                    400,
                    "PASSWORD_RESET_CODE_INVALID");
            }

            var now = DateTime.UtcNow;

            if (user.PasswordResetFailedAttempts >= 5 ||
                user.PasswordResetCodeHash == null ||
                !user.PasswordResetCodeExpiresAtUtc.HasValue ||
                user.PasswordResetCodeExpiresAtUtc.Value <= now)
            {
                throw new AppException(
                    400,
                    "PASSWORD_RESET_CODE_INVALID");
            }

            var codeMatches =
                CryptographicOperations.FixedTimeEquals(
                    Convert.FromHexString(
                        user.PasswordResetCodeHash),
                    Convert.FromHexString(
                        HashEmailVerificationCode(
                            email,
                            request.Code)));

            if (!codeMatches)
            {
                user.PasswordResetFailedAttempts++;

                if (user.PasswordResetFailedAttempts >= 5)
                {
                    user.PasswordResetCodeHash = null;
                    user.PasswordResetCodeExpiresAtUtc = null;
                }

                user.UpdatedAtUtc = now;

                await _context.SaveChangesAsync(
                    cancellationToken);

                await transaction.CommitAsync(
                    cancellationToken);

                throw new AppException(
                    400,
                    "PASSWORD_RESET_CODE_INVALID");
            }

            // Yeni şifreyi kaydet.
            user.PasswordHash = _passwordHasher.HashPassword(
                user,
                request.NewPassword);

            // Şifre sıfırlama kodunu tüket.
            user.PasswordResetCodeHash = null;
            user.PasswordResetCodeExpiresAtUtc = null;
            user.PasswordResetFailedAttempts = 0;

            // Kullanıcı e-posta sahipliğini kanıtladı.
            user.EmailVerified = true;

            // Eski e-posta doğrulama kodlarını temizle.
            user.EmailVerificationCodeHash = null;
            user.EmailVerificationCodeExpiresAtUtc = null;
            user.EmailVerificationFailedAttempts = 0;

            // Eski access token'ları geçersiz hale getir.
            user.TokenVersion++;
            user.UpdatedAtUtc = now;

            // Tüm mevcut refresh token'ları iptal et.
            await _context.RefreshTokens
                .Where(token =>
                    token.UserId == user.Id &&
                    token.RevokedAtUtc == null)
                .ExecuteUpdateAsync(
                    setters => setters.SetProperty(
                        token => token.RevokedAtUtc,
                        now),
                    cancellationToken);

            await _context.SaveChangesAsync(
                cancellationToken);

            await transaction.CommitAsync(
                cancellationToken);
        }


    }
}
