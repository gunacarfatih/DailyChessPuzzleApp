using DailyChessPuzzleApi.Services.Security;
using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Exceptions;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using System.Security.Cryptography;

namespace DailyChessPuzzleApi.Services
{
    public partial class AuthService
    {
        private const int AccountDeletionPasswordMaxAttempts = 5;

        private static readonly TimeSpan AccountDeletionPasswordLockDuration =
            TimeSpan.FromMinutes(30);


        private const int AccountDeletionCodeExpirationMinutes = 5;
        private const int AccountDeletionCodeResendSeconds = 60;
        private const int AccountDeletionMaxFailedAttempts = 5;

        // --------------------------------------------------
        // REQUEST ACCOUNT DELETION CODE
        // --------------------------------------------------

        public async Task RequestAccountDeletionCodeAsync(
            int userId,
            CancellationToken cancellationToken)
        {
            string email;
            string code;
            string issuedCodeHash;
            DateTime issuedAtUtc;

            await using (var transaction = await _context.Database
                .BeginTransactionAsync(cancellationToken))
            {
                var user = await GetLockedUserAsync(
                    userId,
                    cancellationToken);

                if (user == null)
                    throw new AppException(404, "USER_NOT_FOUND");

                // Åifresi bulunan kullanÄ±cÄ±lar mevcut
                // ÅŸifreleriyle hesaplarÄ±nÄ± silmelidir.
                if (!string.IsNullOrWhiteSpace(user.PasswordHash))
                    throw new AppException(
                        400,
                        "CURRENT_PASSWORD_REQUIRED");

                if (string.IsNullOrWhiteSpace(user.GoogleId))
                    throw new AppException(
                        403,
                        "ACCOUNT_DELETION_NOT_ALLOWED");

                if (!user.EmailVerified ||
                    string.IsNullOrWhiteSpace(user.Email))
                {
                    throw new AppException(
                        403,
                        "EMAIL_VERIFICATION_REQUIRED");
                }

                var utcNow = DateTime.UtcNow;

                var now = utcNow.AddTicks(-(utcNow.Ticks % 10));

                // Yeniden kod istemek iÃ§in 60 saniye beklenmelidir.
                if (user.AccountDeletionCodeSentAtUtc.HasValue &&
                    user.AccountDeletionCodeSentAtUtc.Value
                        .AddSeconds(AccountDeletionCodeResendSeconds) > now)
                {
                    throw new AppException(
                        429,
                        "ACCOUNT_DELETION_CODE_COOLDOWN");
                }

                // BeÅŸ hatalÄ± denemeden sonra mevcut kodun
                // geÃ§erlilik sÃ¼resi dolmadan yeni kod verilmez.
                if (user.AccountDeletionFailedAttempts >=
                        AccountDeletionMaxFailedAttempts &&
                    user.AccountDeletionCodeExpiresAtUtc.HasValue &&
                    user.AccountDeletionCodeExpiresAtUtc.Value > now)
                {
                    throw new AppException(
                        429,
                        "ACCOUNT_DELETION_CODE_ATTEMPT_LIMIT");
                }

                if (!user.AccountDeletionCodeExpiresAtUtc.HasValue ||
                    user.AccountDeletionCodeExpiresAtUtc.Value <= now)
                {
                    user.AccountDeletionFailedAttempts = 0;
                }

                _emailSender.EnsureConfigured();

                email = user.Email;
                code = GenerateEmailVerificationCode();

                issuedCodeHash = _otpHashService.Hash(OtpPurpose.AccountDeletion,
                    user.Id,
                    email,
                    code);

                issuedAtUtc = now;

                user.AccountDeletionCodeHash = issuedCodeHash;

                user.AccountDeletionCodeExpiresAtUtc =
                    now.AddMinutes(
                        AccountDeletionCodeExpirationMinutes);

                user.AccountDeletionCodeSentAtUtc = now;

                user.UpdatedAtUtc = now;

                await _context.SaveChangesAsync(cancellationToken);

                await transaction.CommitAsync(cancellationToken);
            }

            // SMTP iÅŸlemi veritabanÄ± transaction'Ä± dÄ±ÅŸÄ±nda yapÄ±lÄ±r.
            try
            {
                await _emailSender.SendAccountDeletionCodeAsync(
                    email,
                    code,
                    cancellationToken);
            }
            catch (OperationCanceledException)
            {
                _logger.LogWarning(
                    "Account deletion email delivery was cancelled.");

                await InvalidateFailedAccountDeletionCodeAsync(
                    userId,
                    issuedCodeHash,
                    issuedAtUtc);

                throw;
            }
            catch (Exception)
            {
                _logger.LogWarning(
                    "Account deletion email delivery failed.");

                await InvalidateFailedAccountDeletionCodeAsync(
                    userId,
                    issuedCodeHash,
                    issuedAtUtc);

                throw new AppException(
                    503,
                    "EMAIL_DELIVERY_FAILED");
            }
        }

        // --------------------------------------------------
        // DELETE ACCOUNT
        // --------------------------------------------------


        private async Task InvalidateFailedAccountDeletionCodeAsync(
            int userId,
            string issuedCodeHash,
            DateTime issuedAtUtc)
        {
            try
            {
                using var cleanupTimeout =
                    new CancellationTokenSource(
                        TimeSpan.FromSeconds(5));

                var now = DateTime.UtcNow;

                await _context.Users
                    .Where(user =>
                        user.Id == userId &&
                        user.AccountDeletionCodeHash == issuedCodeHash &&
                        user.AccountDeletionCodeSentAtUtc == issuedAtUtc)
                    .ExecuteUpdateAsync(
                        setters => setters
                            .SetProperty(
                                user => user.AccountDeletionCodeHash,
                                (string?)null)
                            .SetProperty(
                                user => user.AccountDeletionCodeSentAtUtc,
                                (DateTime?)null)
                            .SetProperty(
                                user => user.UpdatedAtUtc,
                                now),
                        cleanupTimeout.Token);
            }
            catch (Exception)
            {
                _logger.LogError(
                    "Failed to invalidate account deletion verification code.");
            }
        }
        public async Task DeleteAccountAsync(
            int userId,
            DeleteAccountRequest request,
            CancellationToken cancellationToken)
        {
            await using var transaction = await _context.Database
                .BeginTransactionAsync(cancellationToken);

            var user = await GetLockedUserAsync(
                userId,
                cancellationToken);

            if (user == null)
                return;

            // --------------------------------------------------
            // PASSWORD VERIFICATION
            // --------------------------------------------------

            if (!string.IsNullOrWhiteSpace(user.PasswordHash))
            {
                var now = DateTime.UtcNow;

                if (user.AccountDeletionPasswordLockedUntilUtc.HasValue &&
                    user.AccountDeletionPasswordLockedUntilUtc.Value > now)
                {
                    throw new AppException(
                        429,
                        "ACCOUNT_DELETION_PASSWORD_LOCKED");
                }

                if (user.AccountDeletionPasswordLockedUntilUtc.HasValue &&
                    user.AccountDeletionPasswordLockedUntilUtc.Value <= now)
                {
                    user.AccountDeletionPasswordFailedAttempts = 0;
                    user.AccountDeletionPasswordLockedUntilUtc = null;
                }

                if (string.IsNullOrWhiteSpace(request.CurrentPassword))
                {
                    throw new AppException(
                        400,
                        "CURRENT_PASSWORD_REQUIRED");
                }

                var verificationResult =
                    _passwordHasher.VerifyHashedPassword(
                        user,
                        user.PasswordHash,
                        request.CurrentPassword);

                if (verificationResult == PasswordVerificationResult.Failed)
                {
                    user.AccountDeletionPasswordFailedAttempts++;

                    var isLocked =
                        user.AccountDeletionPasswordFailedAttempts >=
                        AccountDeletionPasswordMaxAttempts;

                    if (isLocked)
                    {
                        user.AccountDeletionPasswordLockedUntilUtc =
                            now.Add(AccountDeletionPasswordLockDuration);
                    }

                    user.UpdatedAtUtc = now;

                    await _context.SaveChangesAsync(cancellationToken);
                    await transaction.CommitAsync(cancellationToken);

                    if (isLocked)
                    {
                        throw new AppException(
                            429,
                            "ACCOUNT_DELETION_PASSWORD_LOCKED");
                    }

                    throw new AppException(
                        403,
                        "INVALID_CURRENT_PASSWORD");
                }
            }

            // --------------------------------------------------
            // EMAIL OTP VERIFICATION
            // --------------------------------------------------

            else
            {
                if (string.IsNullOrWhiteSpace(user.GoogleId))
                {
                    throw new AppException(
                        403,
                        "ACCOUNT_DELETION_NOT_ALLOWED");
                }

                if (!user.EmailVerified ||
                    string.IsNullOrWhiteSpace(user.Email))
                {
                    throw new AppException(
                        403,
                        "EMAIL_VERIFICATION_REQUIRED");
                }

                if (string.IsNullOrWhiteSpace(
                        request.VerificationCode))
                {
                    throw new AppException(
                        400,
                        "ACCOUNT_DELETION_CODE_REQUIRED");
                }

                var now = DateTime.UtcNow;

                if (user.AccountDeletionFailedAttempts >=
                    AccountDeletionMaxFailedAttempts)
                {
                    throw new AppException(
                        429,
                        "ACCOUNT_DELETION_CODE_ATTEMPT_LIMIT");
                }

                if (string.IsNullOrWhiteSpace(
                        user.AccountDeletionCodeHash) ||
                    !user.AccountDeletionCodeExpiresAtUtc.HasValue ||
                    user.AccountDeletionCodeExpiresAtUtc.Value <= now)
                {
                    throw new AppException(
                        400,
                        "ACCOUNT_DELETION_CODE_INVALID");
                }

                var isValid = _otpHashService.Verify(
                    OtpPurpose.AccountDeletion,
                    user.Id,
                    user.Email,
                    request.VerificationCode,
                    user.AccountDeletionCodeHash);

                if (!isValid)
                {
                    user.AccountDeletionFailedAttempts++;

                    if (user.AccountDeletionFailedAttempts >=
                        AccountDeletionMaxFailedAttempts)
                    {
                        user.AccountDeletionCodeHash = null;
                    }

                    user.UpdatedAtUtc = now;

                    await _context.SaveChangesAsync(
                        cancellationToken);

                    // HatalÄ± deneme sayÄ±sÄ±nÄ±n rollback
                    // ile kaybolmasÄ±nÄ± engeller.
                    await transaction.CommitAsync(
                        cancellationToken);

                    throw new AppException(
                        400,
                        "ACCOUNT_DELETION_CODE_INVALID");
                }
            }

            // --------------------------------------------------
            // COLLECT USER DATA
            // --------------------------------------------------

            var attemptIds = await _context.PuzzleAttempts
                .Where(attempt => attempt.UserId == userId)
                .Select(attempt => attempt.Id)
                .ToListAsync(cancellationToken);

            var clientId = $"user:{userId}";

            var targets = await _context.LeaderboardScores
                .Where(x =>
                    x.UserId == userId ||
                    x.ClientId == clientId)
                .Select(x => new
                {
                    x.Period,
                    x.PeriodKey,
                    x.CountryCode
                })
                .ToListAsync(cancellationToken);

            var pendingTargets = await _context
                .LeaderboardCacheOutboxDeliveries
                .Where(x =>
                    x.TargetUserId == userId ||
                    x.TargetClientId == clientId)
                .Select(x => new
                {
                    x.Period,
                    x.PeriodKey,
                    x.CountryCode
                })
                .ToListAsync(cancellationToken);

            targets.AddRange(pendingTargets);

            // --------------------------------------------------
            // DELETE USER DATA
            // --------------------------------------------------

            await _context.LeaderboardCacheOutboxDeliveries
                .Where(x =>
                    x.TargetUserId == userId ||
                    x.TargetClientId == clientId)
                .ExecuteDeleteAsync(cancellationToken);

            await _context.LeaderboardCacheOutboxes
                .Where(outbox =>
                    outbox.UserId == userId ||
                    (outbox.PuzzleAttemptId.HasValue &&
                     attemptIds.Contains(
                         outbox.PuzzleAttemptId.Value)))
                .ExecuteDeleteAsync(cancellationToken);

            await _context.BonusPuzzleAssignments
                .Where(assignment =>
                    assignment.UserId == userId)
                .ExecuteDeleteAsync(cancellationToken);

            await _context.PuzzleGameSessions
                .Where(session =>
                    session.UserId == userId)
                .ExecuteDeleteAsync(cancellationToken);

            await _context.LeaderboardScores
                .Where(score =>
                    score.UserId == userId ||
                    score.ClientId == clientId)
                .ExecuteDeleteAsync(cancellationToken);

            await _context.PuzzleAttempts
                .Where(attempt =>
                    attempt.UserId == userId)
                .ExecuteDeleteAsync(cancellationToken);

            // --------------------------------------------------
            // DELETE ARCHIVED DATA
            // --------------------------------------------------

            await _context.Database.ExecuteSqlAsync(
                $"SELECT set_config('checkrix.deletion_user_id', {userId.ToString(System.Globalization.CultureInfo.InvariantCulture)}, true)",
                cancellationToken);

            await _context.Database.ExecuteSqlAsync($"""
                DO $archive$
                BEGIN
                    IF to_regclass('scoring_archive."LeaderboardCacheOutboxDeliveries"') IS NOT NULL THEN
                        DELETE FROM scoring_archive."LeaderboardCacheOutboxDeliveries"
                        WHERE "TargetUserId" = current_setting('checkrix.deletion_user_id')::integer;
                    END IF;

                    IF to_regclass('scoring_archive."LeaderboardCacheOutboxes"') IS NOT NULL THEN
                        DELETE FROM scoring_archive."LeaderboardCacheOutboxes"
                        WHERE "UserId" = current_setting('checkrix.deletion_user_id')::integer;
                    END IF;

                    IF to_regclass('scoring_archive."BonusPuzzleAssignments"') IS NOT NULL THEN
                        DELETE FROM scoring_archive."BonusPuzzleAssignments"
                        WHERE "UserId" = current_setting('checkrix.deletion_user_id')::integer;
                    END IF;

                    IF to_regclass('scoring_archive."PuzzleGameSessions"') IS NOT NULL THEN
                        DELETE FROM scoring_archive."PuzzleGameSessions"
                        WHERE "UserId" = current_setting('checkrix.deletion_user_id')::integer;
                    END IF;

                    IF to_regclass('scoring_archive."LeaderboardScores"') IS NOT NULL THEN
                        DELETE FROM scoring_archive."LeaderboardScores"
                        WHERE "UserId" = current_setting('checkrix.deletion_user_id')::integer;
                    END IF;

                    IF to_regclass('scoring_archive."PuzzleAttempts"') IS NOT NULL THEN
                        DELETE FROM scoring_archive."PuzzleAttempts"
                        WHERE "UserId" = current_setting('checkrix.deletion_user_id')::integer;
                    END IF;
                END;
                $archive$;
                """,
                cancellationToken);

            // --------------------------------------------------
            // LEADERBOARD CACHE REMOVAL
            // --------------------------------------------------

            var removal = new LeaderboardCacheOutbox
            {
                ClientId = clientId
            };

            foreach (var target in targets.Distinct())
            {
                removal.Deliveries.Add(
                    new LeaderboardCacheOutboxDelivery
                    {
                        TargetClientId = clientId,
                        IsRemoval = true,
                        Period = target.Period,
                        PeriodKey = target.PeriodKey,
                        CountryCode = target.CountryCode,

                        CacheKey =
                            LeaderboardCacheKeys.Build(target.Period, target.PeriodKey, target.CountryCode)
                    });
            }

            if (removal.Deliveries.Count > 0)
            {
                _context.LeaderboardCacheOutboxes.Add(removal);
            }

            // --------------------------------------------------
            // DELETE USER
            // --------------------------------------------------

            _context.Users.Remove(user);

            await _context.SaveChangesAsync(cancellationToken);

            await transaction.CommitAsync(cancellationToken);
        }
    }
}
