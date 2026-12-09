using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Security;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Npgsql;

namespace DailyChessPuzzleApi.Services;

public partial class AuthService
{
    private async Task<User> GetEmailChangeUserAsync(
        int userId,
        string password,
        CancellationToken cancellationToken)
    {
        var user = await GetLockedUserAsync(
            userId,
            cancellationToken);

        if (user == null)
        {
            throw new AppException(404, "USER_NOT_FOUND");
        }

        if (!user.EmailVerified)
        {
            throw new AppException(
                403, "EMAIL_VERIFICATION_REQUIRED");
        }

        if (!string.IsNullOrWhiteSpace(user.GoogleId))
        {
            throw new AppException(
                403, "GOOGLE_EMAIL_CHANGE_NOT_ALLOWED");
        }

        if (string.IsNullOrWhiteSpace(user.PasswordHash) ||
            _passwordHasher.VerifyHashedPassword(
                user,
                user.PasswordHash,
                password) == PasswordVerificationResult.Failed)
        {
            throw new AppException(
                401, "INVALID_CREDENTIALS");
        }

        return user;
    }

    private async Task EnsureNewEmailAvailableAsync(
        User user,
        string email,
        CancellationToken cancellationToken)
    {
        if (string.Equals(
                user.Email,
                email,
                StringComparison.OrdinalIgnoreCase))
        {
            throw new AppException(
                400, "EMAIL_UNCHANGED");
        }

        if (await _context.Users.AnyAsync(
                x => x.Id != user.Id && x.Email == email,
                cancellationToken))
        {
            throw new AppException(
                409, "EMAIL_ALREADY_EXISTS");
        }
    }

    public async Task RequestEmailChangeAsync(
        int userId,
        ChangeEmailRequest request,
        CancellationToken cancellationToken)
    {
        var email = request.NewEmail.Trim().ToLowerInvariant();

        await using var transaction =
            await _context.Database.BeginTransactionAsync(
                cancellationToken);

        var user = await GetEmailChangeUserAsync(
            userId,
            request.CurrentPassword,
            cancellationToken);

        await EnsureNewEmailAvailableAsync(
            user,
            email,
            cancellationToken);

        var now = DateTime.UtcNow;

        if (user.EmailChangeLastSentAtUtc.HasValue &&
            user.EmailChangeLastSentAtUtc.Value.AddSeconds(60) > now)
        {
            throw new AppException(
                429, "EMAIL_VERIFICATION_RESEND_COOLDOWN");
        }

        if (!user.EmailChangeWindowStartedAtUtc.HasValue ||
            user.EmailChangeWindowStartedAtUtc.Value.AddHours(1) <= now)
        {
            user.EmailChangeWindowStartedAtUtc = now;
            user.EmailChangeSendCount = 0;
        }

        if (user.EmailChangeSendCount >= 5)
        {
            throw new AppException(
                429, "EMAIL_CHANGE_SEND_LIMIT_EXCEEDED");
        }

        _emailSender.EnsureConfigured();

        var code = GenerateEmailVerificationCode();

        user.PendingEmail = email;

        user.EmailChangeCodeHash =
            _otpHashService.Hash(
                OtpPurpose.EmailChange,
                user.Id,
                email,
                code);

        user.EmailChangeCodeExpiresAtUtc =
            now.AddMinutes(15);

        user.EmailChangeLastSentAtUtc = now;
        user.EmailChangeFailedAttempts = 0;
        user.EmailChangeSendCount++;
        user.UpdatedAtUtc = now;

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
            throw new AppException(
                503, "EMAIL_DELIVERY_FAILED");
        }
    }

    public async Task ConfirmEmailChangeAsync(
        int userId,
        ConfirmEmailChangeRequest request,
        CancellationToken cancellationToken)
    {
        var email = request.NewEmail.Trim().ToLowerInvariant();

        await using var transaction =
            await _context.Database.BeginTransactionAsync(
                cancellationToken);

        var user = await GetEmailChangeUserAsync(
            userId,
            request.CurrentPassword,
            cancellationToken);

        if (user.PendingEmail != email)
        {
            throw new AppException(
                400, "EMAIL_CHANGE_REQUEST_NOT_FOUND");
        }

        if (user.EmailChangeFailedAttempts >= 5)
        {
            throw new AppException(
                429, "EMAIL_VERIFICATION_ATTEMPTS_EXCEEDED");
        }

        if (string.IsNullOrEmpty(user.EmailChangeCodeHash) ||
            !user.EmailChangeCodeExpiresAtUtc.HasValue ||
            user.EmailChangeCodeExpiresAtUtc.Value <= DateTime.UtcNow)
        {
            throw new AppException(
                400, "EMAIL_VERIFICATION_CODE_EXPIRED");
        }

        var valid = _otpHashService.Verify(
            OtpPurpose.EmailChange,
            user.Id,
            email,
            request.Code,
            user.EmailChangeCodeHash);

        if (!valid)
        {
            user.EmailChangeFailedAttempts++;

            if (user.EmailChangeFailedAttempts >= 5)
            {
                user.EmailChangeCodeHash = null;
            }

            await _context.SaveChangesAsync(cancellationToken);
            await transaction.CommitAsync(cancellationToken);

            throw new AppException(
                400, "EMAIL_VERIFICATION_CODE_INVALID");
        }

        await EnsureNewEmailAvailableAsync(
            user,
            email,
            cancellationToken);

        var now = DateTime.UtcNow;

        user.Email = email;
        user.EmailVerified = true;
        user.PendingEmail = null;
        user.EmailChangeCodeHash = null;
        user.EmailChangeCodeExpiresAtUtc = null;
        user.EmailChangeFailedAttempts = 0;

        user.EmailVerificationCodeHash = null;
        user.EmailVerificationCodeExpiresAtUtc = null;
        user.EmailVerificationFailedAttempts = 0;

        user.PasswordResetCodeHash = null;
        user.PasswordResetCodeExpiresAtUtc = null;
        user.AccountDeletionCodeHash = null;
        user.AccountDeletionCodeExpiresAtUtc = null;

        user.TokenVersion++;
        user.UpdatedAtUtc = now;

        try
        {
            await _context.SaveChangesAsync(cancellationToken);

            await _context.RefreshTokens
                .Where(x =>
                    x.UserId == user.Id &&
                    x.RevokedAtUtc == null)
                .ExecuteUpdateAsync(
                    setters => setters.SetProperty(
                        x => x.RevokedAtUtc,
                        now),
                    cancellationToken);

            await transaction.CommitAsync(cancellationToken);
        }
        catch (DbUpdateException exception)
            when (exception.InnerException is PostgresException postgres &&
                  postgres.SqlState == PostgresErrorCodes.UniqueViolation &&
                  postgres.ConstraintName == "IX_Users_Email")
        {
            throw new AppException(
                409, "EMAIL_ALREADY_EXISTS");
        }
    }
}