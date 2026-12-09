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
        public async Task<AuthResponse> GoogleLoginAsync(
    GoogleLoginRequest request,
    CancellationToken cancellationToken)
        {
            var payload = await _googleTokenValidator.ValidateAsync(
                request.IdToken,
                cancellationToken);

            if (string.IsNullOrWhiteSpace(payload.Subject) ||
                string.IsNullOrWhiteSpace(payload.Email) ||
                !payload.EmailVerified)
            {
                throw new AppException(
                    401,
                    "GOOGLE_EMAIL_NOT_VERIFIED");
            }

            const int maxAttempts = 5;

            for (int attempt = 1; attempt <= maxAttempts; attempt++)
            {
                cancellationToken.ThrowIfCancellationRequested();

                try
                {
                    return await ExecuteGoogleLoginAsync(
                        payload,
                        cancellationToken);
                }
                catch (DbUpdateException exception)
                    when (IsGoogleRegistrationConflict(exception))
                {
                    // ExecuteGoogleLoginAsync içerisindeki transaction
                    // dispose edildi ve tamamlanmamış işlem geri alındı.

                    _context.ChangeTracker.Clear();

                    if (attempt == maxAttempts)
                    {
                        throw new AppException(
                            503,
                            "GOOGLE_LOGIN_TEMPORARILY_UNAVAILABLE");
                    }

                    await Task.Delay(
                        Random.Shared.Next(20, 80) * attempt,
                        cancellationToken);
                }
            }

            throw new AppException(
                503,
                "GOOGLE_LOGIN_TEMPORARILY_UNAVAILABLE");
        }


        private async Task<AuthResponse> ExecuteGoogleLoginAsync(
            GoogleJsonWebSignature.Payload payload,
            CancellationToken cancellationToken)
        {
            string googleId = payload.Subject;
            string email = payload.Email.Trim().ToLowerInvariant();

            await using var transaction =
                await _context.Database.BeginTransactionAsync(
                    cancellationToken);

            // Öncelikle Google kimliği üzerinden kullanıcıyı ara.
            var userId = await _context.Users
                .AsNoTracking()
                .Where(x => x.GoogleId == googleId)
                .Select(x => (int?)x.Id)
                .SingleOrDefaultAsync(cancellationToken);

            User user;

            if (userId.HasValue)
            {
                user = await GetLockedUserAsync(
                    userId.Value,
                    cancellationToken)
                    ?? throw new AppException(
                        409,
                        "GOOGLE_ACCOUNT_LINK_REQUIRED");

                // Kullanıcı kilitlendikten sonra kimliği tekrar doğrula.
                if (user.GoogleId != googleId)
                {
                    throw new AppException(
                        409,
                        "GOOGLE_ACCOUNT_LINK_REQUIRED");
                }
            }
            else
            {
                // Google kimliği bulunamadıysa e-posta adresini kontrol et.
                var existingUserId = await _context.Users
                    .AsNoTracking()
                    .Where(x => x.Email == email)
                    .Select(x => (int?)x.Id)
                    .SingleOrDefaultAsync(cancellationToken);

                if (existingUserId.HasValue)
                {
                    var existingUser = await GetLockedUserAsync(
                        existingUserId.Value,
                        cancellationToken);

                    // Eş zamanlı hesap bağlama işlemi tamamlanmış olabilir.
                    if (existingUser != null &&
                        existingUser.GoogleId == googleId)
                    {
                        user = existingUser;
                    }
                    else
                    {
                        // E-posta eşleşmesi tek başına mevcut hesabı
                        // devralmak için yeterli değildir.
                        throw new AppException(
                            409,
                            "GOOGLE_ACCOUNT_LINK_REQUIRED");
                    }
                }
                else
                {
                    string username = await GenerateGoogleUsernameAsync(
                        email,
                        cancellationToken);

                    user = new User
                    {
                        Username = username,

                        FirstName =
                            payload.GivenName?.Trim() ?? string.Empty,

                        LastName =
                            payload.FamilyName?.Trim() ?? string.Empty,

                        Email = email,
                        GoogleId = googleId,

                        EmailVerified = true,
                        EmailVerificationCodeHash = null,
                        EmailVerificationCodeExpiresAtUtc = null,
                        EmailVerificationFailedAttempts = 0,

                        PasswordHash = null,

                        CountryCode = null,
                        CountryChangedAtUtc = null,

                        CreatedAtUtc = DateTime.UtcNow
                    };

                    _context.Users.Add(user);

                    await _context.SaveChangesAsync(
                        cancellationToken);
                }
            }

            if (!string.Equals(
                    user.Email,
                    email,
                    StringComparison.OrdinalIgnoreCase))
            {
                throw new AppException(
                    403,
                    "GOOGLE_EMAIL_MISMATCH");
            }

            if (!user.EmailVerified)
            {
                throw new AppException(
                    403,
                    "EMAIL_VERIFICATION_REQUIRED");
            }

            var response = await CreateAuthResponseAsync(
                user,
                cancellationToken);

            await transaction.CommitAsync(
                cancellationToken);

            return response;
        }


        private static bool IsGoogleRegistrationConflict(
            DbUpdateException exception)
        {
            return exception.InnerException is PostgresException postgres &&
                   postgres.SqlState == PostgresErrorCodes.UniqueViolation &&
                   postgres.ConstraintName is
                       "IX_Users_Email" or
                       "IX_Users_Username" or
                       "IX_Users_NormalizedUsername" or
                       "IX_Users_GoogleId";
        }

        public async Task LinkGoogleAccountAsync(
            int userId,
            LinkGoogleAccountRequest request,
            CancellationToken cancellationToken)
        {
            var payload = await _googleTokenValidator.ValidateAsync(
                request.IdToken,
                cancellationToken);

            await using var transaction =
                await _context.Database.BeginTransactionAsync(
                    cancellationToken);

            var user = await GetLockedUserAsync(
                userId,
                cancellationToken);

            if (user == null)
            {
                throw new AppException(
                    404,
                    "USER_NOT_FOUND");
            }

            if (!user.EmailVerified)
            {
                throw new AppException(
                    403,
                    "EMAIL_VERIFICATION_REQUIRED");
            }

            if (string.IsNullOrWhiteSpace(user.PasswordHash))
            {
                throw new AppException(
                    409,
                    "PASSWORD_NOT_SET");
            }

            // Mevcut hesap şifresini doğrula.
            if (_passwordHasher.VerifyHashedPassword(
                    user,
                    user.PasswordHash,
                    request.CurrentPassword)
                == PasswordVerificationResult.Failed)
            {
                throw new AppException(
                    401,
                    "INVALID_CREDENTIALS");
            }

            // Google hesabının doğrulanmış olduğunu ve
            // mevcut hesapla aynı e-posta adresine sahip
            // olduğunu kontrol et.
            if (string.IsNullOrWhiteSpace(payload.Subject) ||
                !payload.EmailVerified ||
                !string.Equals(
                    payload.Email?.Trim(),
                    user.Email,
                    StringComparison.OrdinalIgnoreCase))
            {
                throw new AppException(
                    403,
                    "GOOGLE_EMAIL_MISMATCH");
            }

            // Farklı bir Google hesabı zaten bağlıysa reddet.
            if (!string.IsNullOrWhiteSpace(user.GoogleId) &&
                user.GoogleId != payload.Subject)
            {
                throw new AppException(
                    409,
                    "GOOGLE_ACCOUNT_ALREADY_LINKED");
            }

            // Google kimliğinin başka kullanıcıya ait
            // olmadığını kontrol et.
            var alreadyLinked = await _context.Users.AnyAsync(
                x => x.Id != userId &&
                     x.GoogleId == payload.Subject,
                cancellationToken);

            if (alreadyLinked)
            {
                throw new AppException(
                    409,
                    "GOOGLE_ACCOUNT_ALREADY_LINKED");
            }

            // Aynı Google hesabı zaten bağlıysa
            // işlemi idempotent olarak başarılı kabul et.
            if (user.GoogleId == payload.Subject &&
                user.EmailVerified)
            {
                await transaction.CommitAsync(
                    cancellationToken);

                return;
            }

            InvalidatePendingEmailChange(user);
            user.GoogleId = payload.Subject;
            user.EmailVerified = true;

            // Artık e-posta doğrulama koduna ihtiyaç yok.
            user.EmailVerificationCodeHash = null;
            user.EmailVerificationCodeExpiresAtUtc = null;
            user.EmailVerificationFailedAttempts = 0;

            // Daha önce üretilmiş şifre sıfırlama
            // kodlarını geçersiz hale getir.
            user.PasswordResetCodeHash = null;
            user.PasswordResetCodeExpiresAtUtc = null;
            user.PasswordResetFailedAttempts = 0;

            user.UpdatedAtUtc = DateTime.UtcNow;

            try
            {
                await _context.SaveChangesAsync(
                    cancellationToken);

                await transaction.CommitAsync(
                    cancellationToken);
            }
            catch (DbUpdateException exception)
                when (
                    exception.InnerException is PostgresException postgres &&
                    postgres.SqlState == PostgresErrorCodes.UniqueViolation &&
                    postgres.ConstraintName == "IX_Users_GoogleId")
            {
                await transaction.RollbackAsync(
                    cancellationToken);

                _context.ChangeTracker.Clear();

                throw new AppException(
                    409,
                    "GOOGLE_ACCOUNT_ALREADY_LINKED");
            }
        }


        private async Task<string> GenerateGoogleUsernameAsync(
            string email,
            CancellationToken cancellationToken)
        {
            string emailPrefix = email.Split('@')[0];

            string baseUsername = new string(
                emailPrefix
                    .ToLowerInvariant()
                    .Select(character =>
                        char.IsLetterOrDigit(character) ||
                        character == '_'
                            ? character
                            : '_')
                    .ToArray());

            if (baseUsername.Length < 3)
                baseUsername = "user";

            if (baseUsername.Length > 45)
                baseUsername = baseUsername[..45];

            string username = baseUsername;
            int suffix = 1;

            while (await UsernameExistsAsync(username, cancellationToken))
            {
                username = $"{baseUsername}{suffix}";
                suffix++;
            }

            return username;
        }

    }
}
