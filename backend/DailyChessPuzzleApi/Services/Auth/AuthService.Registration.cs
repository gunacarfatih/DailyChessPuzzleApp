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

            _context.Users.Add(user);

            try
            {
                await _context.SaveChangesAsync(
                    cancellationToken);
            }
            catch (DbUpdateException exception)
                when (
                    exception.InnerException is PostgresException postgres &&
                    postgres.SqlState == PostgresErrorCodes.UniqueViolation)
            {
                _context.Entry(user).State = EntityState.Detached;

                switch (postgres.ConstraintName)
                {
                    case "IX_Users_Email":
                        throw new AppException(
                            409,
                            "EMAIL_ALREADY_EXISTS");

                    case "IX_Users_Username":
                    case "IX_Users_NormalizedUsername":
                        throw new AppException(
                            409,
                            "USERNAME_ALREADY_EXISTS");

                    default:
                        throw;
                }
            }

            return new RegistrationResponse
            {
                Email = email
            };
        }


    }
}
