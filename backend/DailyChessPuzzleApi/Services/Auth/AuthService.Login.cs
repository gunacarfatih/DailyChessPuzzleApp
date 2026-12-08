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
        public async Task<AuthResponse> LoginAsync(
    LoginRequest request,
    CancellationToken cancellationToken)
        {
            string email = request.Email
                .Trim()
                .ToLowerInvariant();

            await using var transaction =
                await _context.Database.BeginTransactionAsync(
                    cancellationToken);

            var userId = await _context.Users
                .AsNoTracking()
                .Where(x => x.Email == email)
                .Select(x => (int?)x.Id)
                .SingleOrDefaultAsync(cancellationToken);

            if (!userId.HasValue)
                throw new AppException(
                    401,
                    "INVALID_CREDENTIALS");

            var user = await GetLockedUserAsync(
                userId.Value,
                cancellationToken);

            if (user == null ||
                user.Email != email ||
                string.IsNullOrEmpty(user.PasswordHash))
            {
                throw new AppException(
                    401,
                    "INVALID_CREDENTIALS");
            }

            var verificationResult =
                _passwordHasher.VerifyHashedPassword(
                    user,
                    user.PasswordHash,
                    request.Password);

            if (verificationResult ==
                PasswordVerificationResult.Failed)
            {
                throw new AppException(
                    401,
                    "INVALID_CREDENTIALS");
            }

            if (!user.EmailVerified)
            {
                throw new AppException(
                    403,
                    "EMAIL_VERIFICATION_REQUIRED");
            }

            if (verificationResult ==
                PasswordVerificationResult.SuccessRehashNeeded)
            {
                user.PasswordHash =
                    _passwordHasher.HashPassword(
                        user,
                        request.Password);

                user.UpdatedAtUtc = DateTime.UtcNow;

                await _context.SaveChangesAsync(
                    cancellationToken);
            }

            var response = await CreateAuthResponseAsync(
                user,
                cancellationToken);

            await transaction.CommitAsync(
                cancellationToken);

            return response;
        }

    }
}
