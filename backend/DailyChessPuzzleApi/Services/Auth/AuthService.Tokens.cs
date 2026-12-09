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
        private Task<int?> FindTokenOwnerAsync(
            string tokenHash, CancellationToken cancellationToken) =>
            _context.RefreshTokens.AsNoTracking()
                .Where(token => token.TokenHash == tokenHash)
                .Select(token => (int?)token.UserId)
                .SingleOrDefaultAsync(cancellationToken);

        public async Task<AuthResponse> RefreshAsync(
            RefreshTokenRequest request,
            CancellationToken cancellationToken)
        {
            await using var transaction = await _context.Database
                .BeginTransactionAsync(cancellationToken);
            var tokenHash = HashRefreshToken(request.RefreshToken);
            var userId = await FindTokenOwnerAsync(tokenHash, cancellationToken);
            if (!userId.HasValue)
                throw new AppException(401, "INVALID_REFRESH_TOKEN");

            var user = await GetLockedUserAsync(userId.Value, cancellationToken);
            if (user == null)
            {
                throw new AppException(
                    401,
                    "INVALID_REFRESH_TOKEN");
            }

            if (!user.EmailVerified)
            {
                throw new AppException(
                    403,
                    "EMAIL_VERIFICATION_REQUIRED");
            }

            var refreshToken = await _context.RefreshTokens
                .FromSqlInterpolated($"""
                    SELECT * FROM "RefreshTokens"
                    WHERE "TokenHash" = {tokenHash} FOR UPDATE
                    """)
                .SingleOrDefaultAsync(cancellationToken);
            if (refreshToken != null)
                await _context.Entry(refreshToken).ReloadAsync(cancellationToken);

            var now = DateTime.UtcNow;
            if (refreshToken == null || refreshToken.UserId != user.Id ||
                refreshToken.ExpiresAtUtc <= now)
                throw new AppException(401, "INVALID_REFRESH_TOKEN");

            if (refreshToken.RevokedAtUtc.HasValue &&
                !string.IsNullOrWhiteSpace(refreshToken.ReplacedByTokenHash))
            {
                await _context.RefreshTokens
                    .Where(token => token.UserId == user.Id &&
                        token.FamilyId == refreshToken.FamilyId &&
                        token.RevokedAtUtc == null)
                    .ExecuteUpdateAsync(setters => setters.SetProperty(
                        token => token.RevokedAtUtc, now), cancellationToken);
                user.TokenVersion++;
                user.UpdatedAtUtc = now;
                await _context.SaveChangesAsync(cancellationToken);
                await transaction.CommitAsync(cancellationToken);
                throw new AppException(401, "REFRESH_TOKEN_REUSE_DETECTED");
            }

            if (refreshToken.RevokedAtUtc.HasValue)
                throw new AppException(401, "INVALID_REFRESH_TOKEN");

            refreshToken.RevokedAtUtc = now;
            var response = await CreateAuthResponseAsync(
                user, cancellationToken, refreshToken.FamilyId);
            refreshToken.ReplacedByTokenHash = HashRefreshToken(response.RefreshToken!);
            await _context.SaveChangesAsync(cancellationToken);
            await transaction.CommitAsync(cancellationToken);
            return response;
        }

        public async Task LogoutAsync(
            RefreshTokenRequest request,
            CancellationToken cancellationToken)
        {
            await using var transaction = await _context.Database
                .BeginTransactionAsync(cancellationToken);
            var tokenHash = HashRefreshToken(request.RefreshToken);
            var userId = await FindTokenOwnerAsync(tokenHash, cancellationToken);
            if (!userId.HasValue ||
                await GetLockedUserAsync(userId.Value, cancellationToken) == null)
                return;

            var token = await _context.RefreshTokens.AsNoTracking()
                .SingleOrDefaultAsync(x => x.TokenHash == tokenHash &&
                    x.UserId == userId.Value, cancellationToken);
            if (token == null)
                return;

            var now = DateTime.UtcNow;
            await _context.RefreshTokens
                .Where(x => x.UserId == userId.Value &&
                    x.FamilyId == token.FamilyId && x.RevokedAtUtc == null)
                .ExecuteUpdateAsync(setters => setters.SetProperty(
                    x => x.RevokedAtUtc, now), cancellationToken);
            await transaction.CommitAsync(cancellationToken);
        }

        private async Task<AuthResponse> CreateAuthResponseAsync(
            User user,
            CancellationToken cancellationToken,
            Guid? refreshTokenFamilyId = null)
        {
            if (!user.EmailVerified)
            {
                throw new AppException(
                    403,
                    "EMAIL_VERIFICATION_REQUIRED");
            }

            DateTime expiresAtUtc = DateTime.UtcNow.AddMinutes(
                _jwtSettings.ExpirationMinutes);

            var claims = new List<Claim>
            {
                new Claim(
                    JwtRegisteredClaimNames.Sub,
                    user.Id.ToString()),

                new Claim(
                    ClaimTypes.NameIdentifier,
                    user.Id.ToString()),

                new Claim(
                    ClaimTypes.Name,
                    user.Username),

                new Claim(
                    JwtRegisteredClaimNames.Email,
                    user.Email),

                new Claim(
                    "token_version",
                    user.TokenVersion.ToString())
            };

            var key = new SymmetricSecurityKey(
                Encoding.UTF8.GetBytes(_jwtSettings.Secret));

            var credentials = new SigningCredentials(
                key,
                SecurityAlgorithms.HmacSha256);

            var token = new JwtSecurityToken(
                issuer: _jwtSettings.Issuer,
                audience: _jwtSettings.Audience,
                claims: claims,
                expires: expiresAtUtc,
                signingCredentials: credentials);

            var refreshToken = Convert.ToBase64String(
                    RandomNumberGenerator.GetBytes(48))
                .TrimEnd('=')
                .Replace('+', '-')
                .Replace('/', '_');
            var refreshTokenExpiresAtUtc = DateTime.UtcNow.AddDays(30);
            _context.RefreshTokens.Add(new RefreshToken
            {
                UserId = user.Id,
                TokenHash = HashRefreshToken(refreshToken),
                FamilyId = refreshTokenFamilyId ?? Guid.NewGuid(),
                CreatedAtUtc = DateTime.UtcNow,
                ExpiresAtUtc = refreshTokenExpiresAtUtc
            });
            await _context.SaveChangesAsync(cancellationToken);


            return new AuthResponse
            {
                UserId = user.Id,
                Username = user.Username,
                FirstName = user.FirstName,
                LastName = user.LastName,
                Email = user.Email,
                CountryCode = user.CountryCode,
                EmailVerified = user.EmailVerified,
                HasGoogleAccount = !string.IsNullOrWhiteSpace(user.GoogleId),
                HasPassword = !string.IsNullOrWhiteSpace(
                    user.PasswordHash),
                AccessToken = new JwtSecurityTokenHandler()
                    .WriteToken(token),
                ExpiresAtUtc = expiresAtUtc,
                RefreshToken = refreshToken,
                RefreshTokenExpiresAtUtc = refreshTokenExpiresAtUtc
            };
        }

        private static string HashRefreshToken(string token) =>
            Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(token)));

    }
}
