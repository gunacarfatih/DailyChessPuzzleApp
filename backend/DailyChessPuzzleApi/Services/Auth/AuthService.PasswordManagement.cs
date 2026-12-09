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
        public async Task SetPasswordAsync(
    int userId,
    SetPasswordRequest request,
    CancellationToken cancellationToken)
        {
            await using var transaction =
                await _context.Database.BeginTransactionAsync(
                    cancellationToken);

            var user = await GetLockedUserAsync(
                userId,
                cancellationToken);

            if (user == null)
                throw new KeyNotFoundException(
                    "USER_NOT_FOUND");

            if (!string.IsNullOrWhiteSpace(
                user.PasswordHash))
            {
                throw new AppException(
                    409,
                    "PASSWORD_ALREADY_SET");
            }

            InvalidatePendingEmailChange(user);
            user.PasswordHash =
                _passwordHasher.HashPassword(
                    user,
                    request.NewPassword);

            user.UpdatedAtUtc = DateTime.UtcNow;

            await _context.SaveChangesAsync(
                cancellationToken);

            await transaction.CommitAsync(
                cancellationToken);
        }

        public async Task ChangePasswordAsync(
            int userId,
            ChangePasswordRequest request,
            CancellationToken cancellationToken)
        {
            await using var transaction =
                await _context.Database.BeginTransactionAsync(
                    cancellationToken);

            var user = await GetLockedUserAsync(userId, cancellationToken);

            if (user == null)
                throw new KeyNotFoundException("USER_NOT_FOUND");

            if (string.IsNullOrWhiteSpace(user.PasswordHash))
            {
                throw new AppException(
                    409,
                    "PASSWORD_NOT_SET");
            }

            var verificationResult =
                _passwordHasher.VerifyHashedPassword(
                    user,
                    user.PasswordHash,
                    request.CurrentPassword);

            if (verificationResult ==
                PasswordVerificationResult.Failed)
            {
                throw new UnauthorizedAccessException(
                    "INVALID_CURRENT_PASSWORD");
            }



            try
            {
                var now = DateTime.UtcNow;

                InvalidatePendingEmailChange(user);
                user.PasswordHash = _passwordHasher.HashPassword(
                    user,
                    request.NewPassword);

                user.UpdatedAtUtc = now;
                user.TokenVersion++;

                await _context.RefreshTokens
                    .Where(token =>
                        token.UserId == userId &&
                        token.RevokedAtUtc == null)
                    .ExecuteUpdateAsync(
                        setters => setters.SetProperty(
                            token => token.RevokedAtUtc,
                            now),
                        cancellationToken);

                await _context.SaveChangesAsync(cancellationToken);

                await transaction.CommitAsync(cancellationToken);
            }
            catch
            {
                await transaction.RollbackAsync(cancellationToken);
                throw;
            }
        }

    }
}
