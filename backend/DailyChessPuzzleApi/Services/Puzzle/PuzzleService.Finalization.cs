using System.Collections.Immutable;
using System.Diagnostics;
using System.Globalization;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Options;
using Npgsql;

namespace DailyChessPuzzleApi.Services
{
    public partial class PuzzleService
    {
        private async Task<BonusPuzzleSubmitResponse> PersistBonusAsync(
            int userId,
            DateOnly today,
            GameSession? game,
            CancellationToken cancellationToken)
        {
            await using var transaction =
                await _context.Database.BeginTransactionAsync(
                    cancellationToken);

            try
            {
                var assignment = await GetLockedBonusAssignmentAsync(
                    userId,
                    today,
                    cancellationToken);

                if (assignment == null)
                    throw new KeyNotFoundException("BONUS_NOT_FOUND");

                if (game != null && (assignment.Id != game.Id ||
                    assignment.PuzzleId != game.PuzzleId || assignment.PuzzleDate != game.PuzzleDate))
                    throw new AppException(409, "SESSION_CONFLICT");

                var cachedPuzzle = await GetCachedPuzzleAsync(assignment.PuzzleId, cancellationToken);

                if (assignment.PuzzleAttemptId.HasValue &&
                    assignment.PuzzleAttempt == null)
                {
                    throw new AppException(
                        500,
                        "BONUS_ATTEMPT_NOT_FOUND");
                }

                if (assignment.PuzzleAttempt != null)
                {
                    await transaction.CommitAsync(cancellationToken);

                    return new BonusPuzzleSubmitResponse
                    {
                        Score = assignment.PuzzleAttempt.Score,
                        Seconds = assignment.PuzzleAttempt.Seconds,
                        IsCompleted = true,
                        IsScoreDepleted = assignment.PuzzleAttempt.IsScoreDepleted,
                        Message = "Bonus sonucu daha önce kaydedilmiş."
                    };
                }

                if (assignment.IsCompleted)
                {
                    await transaction.CommitAsync(cancellationToken);

                    return new BonusPuzzleSubmitResponse
                    {
                        Score = 0,
                        Seconds = BonusDurationSeconds,
                        IsCompleted = true,
                        IsScoreDepleted = assignment.IsScoreDepleted,
                        Message = "Bonus süresi doldu."
                    };
                }

                if (!assignment.StartedAtUtc.HasValue)
                    throw new AppException(409, "BONUS_NOT_STARTED");

                if (game == null)
                    throw new AppException(409, "SESSION_NOT_FOUND");

                ApplyBonusProgress(assignment, game);

                var now = DateTime.UtcNow;

                if (!assignment.CompletedAtUtc.HasValue)
                {
                    if (!IsBonusTimeExpired(assignment, now))
                        throw new AppException(409, "BONUS_NOT_SOLVED");

                    CalculateBonusScore(assignment, cachedPuzzle, now, false);
                    assignment.IsCompleted = true;

                    await _context.SaveChangesAsync(cancellationToken);
                    await transaction.CommitAsync(cancellationToken);

                    return new BonusPuzzleSubmitResponse
                    {
                        Score = 0,
                        Seconds = BonusDurationSeconds,
                        IsCompleted = true,
                        IsScoreDepleted = assignment.IsScoreDepleted,
                        Message = "Bonus süresi doldu."
                    };
                }

                var result = CalculateBonusScore(assignment, cachedPuzzle, assignment.CompletedAtUtc.Value, true);

                if (!result.IsSuccessful && !assignment.IsScoreDepleted)
                {
                    assignment.IsCompleted = true;
                    await _context.SaveChangesAsync(cancellationToken);
                    await transaction.CommitAsync(cancellationToken);

                    return new BonusPuzzleSubmitResponse
                    {
                        Score = 0m,
                        Seconds = BonusDurationSeconds,
                        IsCompleted = true,
                        IsScoreDepleted = assignment.IsScoreDepleted,
                        Message = "Bonus süresi doldu."
                    };
                }

                var seconds = (int)Math.Min(BonusDurationSeconds,
                    Math.Ceiling(result.TotalElapsedMilliseconds / 1000m));
                decimal score = assignment.IsScoreDepleted ? 0m : result.Score;

                var userExists = await _context.Users
                    .AnyAsync(
                        x => x.Id == userId,
                        cancellationToken);

                if (!userExists)
                    throw new UnauthorizedAccessException("USER_NOT_FOUND");

                var countryCode = assignment.CountryCode;

                var attempt = new PuzzleAttempt
                {
                    PuzzleId = assignment.PuzzleId,
                    UserId = userId,
                    ClientId = null,
                    Seconds = seconds,
                    WrongMoves = assignment.WrongMoves,
                    UsedHint = assignment.UsedHint,
                    HintCount = assignment.HintCount,
                    IsScoreDepleted = assignment.IsScoreDepleted,
                    Score = score,
                    CountryCode = countryCode,
                    PlayedOn = today,
                    SubmittedAtUtc = now
                };

                _context.PuzzleAttempts.Add(attempt);

                await _context.SaveChangesAsync(cancellationToken);

                var bonusRating = await _context.Puzzles.AsNoTracking()
                    .Where(x => x.Id == assignment.PuzzleId)
                    .Select(x => x.Rating)
                    .FirstAsync(cancellationToken);
                if (score > 0m && !attempt.IsScoreDepleted)
                {
                    await ProfileProgression.AwardAsync(
                        _context, userId, attempt, "bonus",
                        ProfileProgression.DifficultyBonus(bonusRating),
                        assignment.WrongMoves, assignment.UsedHint, cancellationToken);
                }

                assignment.PuzzleAttemptId = attempt.Id;
                assignment.IsCompleted = true;

                await CreateLeaderboardOutboxEntriesAsync(
                    attempt.Id,
                    userId,
                    today,
                    countryCode,
                    cancellationToken);

                await _context.SaveChangesAsync(cancellationToken);

                await transaction.CommitAsync(cancellationToken);
                _outboxSignal?.Notify();

                _logger.LogInformation(
                    "Bonus puzzle result saved. UserId: {UserId}, PuzzleId: {PuzzleId}, Score: {Score}",
                    userId,
                    assignment.PuzzleId,
                    score);

                return new BonusPuzzleSubmitResponse
                {
                    Score = score,
                    Seconds = seconds,
                    IsCompleted = true,
                    IsScoreDepleted = assignment.IsScoreDepleted,
                    Message = assignment.IsScoreDepleted
                        ? "Bonus puanınız tükendi."
                        : "Bonus puanınız kaydedildi."
                };
            }
            catch
            {
                await transaction.RollbackAsync(cancellationToken);
                throw;
            }
        }

        // ---------------------------------------------------------
        // GÜNLÜK OTURUMU SONUÇLANDIRMA
        // ---------------------------------------------------------

        private async Task<(decimal Score, bool OutboxCreated)> FinalizeDailySessionAsync(
            PuzzleGameSession session,
            CachedPuzzle cachedPuzzle,
            DateOnly today,
            CancellationToken cancellationToken)
        {
            if (!session.IsCompleted)
                throw new AppException(409, "SESSION_NOT_COMPLETED");

            // Her oturum kendi puanını alır.
            decimal score = CalculateDailySessionScore(session, cachedPuzzle);
            await _context.SaveChangesAsync(cancellationToken);

            // Aynı bulmacayı tamamlayan oturumları sıraya al.
            // Kilit transaction tamamlanana kadar tutulur.
            var lockedPuzzle = await _context.Puzzles
                .FromSqlInterpolated(
                    $"""
                    SELECT *
                    FROM "Puzzles"
                    WHERE "Id" = {session.PuzzleId}
                    FOR UPDATE
                    """)
                .AsNoTracking()
                .FirstOrDefaultAsync(cancellationToken);

            if (lockedPuzzle == null)
                throw new KeyNotFoundException("PUZZLE_NOT_FOUND");

            var previousQuery = _context.PuzzleAttempts
                .Where(x =>
                    x.PuzzleId == session.PuzzleId &&
                    x.PlayedOn == today);

            previousQuery = session.UserId.HasValue
                ? previousQuery.Where(x =>
                    x.UserId == session.UserId.Value)
                : previousQuery.Where(x =>
                    x.UserId == null &&
                    x.ClientId == session.ClientId);

            var previousAttempt = await previousQuery
                .FirstOrDefaultAsync(cancellationToken);

            // Daha önce başarılı çözüm varsa yeni PuzzleAttempt,
            // leaderboard veya bonus kaydı oluşturma.
            if (previousAttempt != null)
                return (score, false);

            var seconds = CalculateDailySessionSeconds(session);
            var completedAt = session.CompletedAtUtc ?? DateTime.UtcNow;

            var countryCode = session.UserId.HasValue
                ? session.CountryCode
                : null;

            var attempt = new PuzzleAttempt
            {
                PuzzleId = session.PuzzleId,
                UserId = session.UserId,
                ClientId = session.UserId.HasValue
                    ? null
                    : session.ClientId,
                Seconds = seconds,
                WrongMoves = session.WrongMoves,
                UsedHint = session.UsedHint,
                HintCount = session.HintCount,
                IsScoreDepleted = session.IsScoreDepleted,
                Score = score,
                CountryCode = countryCode,
                PlayedOn = today,
                SubmittedAtUtc = completedAt
            };

            _context.PuzzleAttempts.Add(attempt);

            await _context.SaveChangesAsync(cancellationToken);

            // Yalnızca kayıtlı kullanıcılar leaderboard sistemine dahil edilir.
            // Misafirlerin PuzzleAttempt kayıtları tutulur ancak Outbox oluşturulmaz.
            if (session.UserId.HasValue)
            {
                var rating = await _context.Puzzles.AsNoTracking()
                    .Where(x => x.Id == session.PuzzleId)
                    .Select(x => x.Rating)
                    .FirstAsync(cancellationToken);
                if (score > 0m && !attempt.IsScoreDepleted)
                {
                    await ProfileProgression.AwardAsync(
                        _context, session.UserId.Value, attempt, "daily",
                        ProfileProgression.DifficultyBonus(rating),
                        session.WrongMoves, session.UsedHint, cancellationToken);
                }
                await CreateLeaderboardOutboxEntriesAsync(
                    attempt.Id,
                    session.UserId.Value,
                    today,
                    countryCode,
                    cancellationToken);

                await _context.SaveChangesAsync(cancellationToken);

            }

            _logger.LogInformation(
                "Daily puzzle result saved. PuzzleId: {PuzzleId}, UserId: {UserId}, SessionId: {SessionId}, Score: {Score}",
                session.PuzzleId,
                session.UserId,
                session.Id,
                score);

            return (score, session.UserId.HasValue);
        }

    }
}
