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
        // All refresh, logout and password-change operations acquire the user
        // lock before touching refresh token rows.
        private async Task<User?> GetLockedUserAsync(
            int userId, CancellationToken cancellationToken)
        {
            var user = await _context.Users
                .FromSqlInterpolated($"""
                    SELECT * FROM "Users" WHERE "Id" = {userId} FOR UPDATE
                    """)
                .SingleOrDefaultAsync(cancellationToken);
            if (user != null)
                await _context.Entry(user).ReloadAsync(cancellationToken);
            return user;
        }

        private Task<bool> UsernameExistsAsync(
            string username,
            CancellationToken cancellationToken)
        {
            // Use the same PostgreSQL lower() rule as the generated column.
            // FromSqlInterpolated parameterizes the supplied username.
            return _context.Users
                .FromSqlInterpolated($"""
                    SELECT * FROM "Users"
                    WHERE "NormalizedUsername" = lower({username})
                    """)
                .AsNoTracking()
                .AnyAsync(cancellationToken);
        }

        private static string GenerateEmailVerificationCode() =>
            RandomNumberGenerator.GetInt32(0, 1_000_000).ToString("D6");

        private string HashEmailVerificationCode(string email, string code)
        {
            var key = Encoding.UTF8.GetBytes(_jwtSettings.Secret);
            var value = Encoding.UTF8.GetBytes($"{email}:{code}");
            return Convert.ToHexString(HMACSHA256.HashData(key, value));
        }

        private string HashAccountDeletionCode(
            int userId,
            string email,
            string code)
        {
            var key = Encoding.UTF8.GetBytes(_jwtSettings.Secret);

            var value = Encoding.UTF8.GetBytes(
                $"account-deletion:{userId}:{email.Trim().ToLowerInvariant()}:{code}");

            return Convert.ToHexString(
                HMACSHA256.HashData(key, value));
        }
    }
}
