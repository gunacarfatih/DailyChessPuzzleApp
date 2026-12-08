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
        public async Task<BonusPuzzleResponse> GetBonusAsync(
            int userId,
            CancellationToken cancellationToken = default)
        {
            var today = DateOnly.FromDateTime(DateTime.UtcNow);

            var assignment = await _context.BonusPuzzleAssignments
                .Include(x => x.PuzzleAttempt)
                .FirstOrDefaultAsync(
                    x => x.UserId == userId &&
                         x.PuzzleDate == today,
                    cancellationToken);

            if (assignment == null)
            {
                return new BonusPuzzleResponse
                {
                    IsEligible = false
                };
            }

            return await ReadBonusAsync(assignment,
                await GetCachedPuzzleAsync(assignment.PuzzleId, cancellationToken), cancellationToken);
        }

        public async Task<BonusPuzzleResponse> StartBonusAsync(
            int userId,
            CancellationToken cancellationToken = default)
        {
            var today = DateOnly.FromDateTime(DateTime.UtcNow);

            await using var transaction =
                await _context.Database.BeginTransactionAsync(
                    cancellationToken);

            try
            {
                await EnsureLockedUserAsync(userId, cancellationToken);
                await TryCreateBonusAssignmentAsync(userId, null, today, cancellationToken);

                var assignment = await GetLockedBonusAssignmentAsync(
                    userId,
                    today,
                    cancellationToken);

                if (assignment == null)
                {
                    await transaction.CommitAsync(cancellationToken);

                    return new BonusPuzzleResponse
                    {
                        IsEligible = false
                    };
                }

                var cachedPuzzle = await GetCachedPuzzleAsync(assignment.PuzzleId, cancellationToken);

                if (!assignment.StartedAtUtc.HasValue &&
                    !assignment.IsCompleted)
                {
                    var user = await _context.Users
                        .AsNoTracking()
                        .Where(x => x.Id == userId)
                        .Select(x => new { x.CountryCode })
                        .FirstOrDefaultAsync(cancellationToken);

                    if (user == null)
                        throw new UnauthorizedAccessException("USER_NOT_FOUND");

                    var game = await _sessions.GetAsync(GameSessionType.Bonus, assignment.Id);
                    if (game == null)
                    {
                        var now = DateTime.UtcNow;
                        game = new GameSession
                        {
                            Id = assignment.Id,
                            Type = GameSessionType.Bonus,
                            UserId = userId,
                            PuzzleId = assignment.PuzzleId,
                            PuzzleDate = assignment.PuzzleDate,
                            CountryCode = NormalizeCountryCode(user.CountryCode),
                            CreatedAtUtc = assignment.CreatedAtUtc,
                            StartedAtUtc = now,
                            DeadlineUtc = now.AddSeconds(BonusDurationSeconds)
                        };
                        if (!await _sessions.CreateAsync(game))
                            throw new AppException(409, "SESSION_CONFLICT");
                    }

                    if (game.UserId != userId || game.PuzzleId != assignment.PuzzleId ||
                        game.PuzzleDate != assignment.PuzzleDate)
                        throw new AppException(409, "SESSION_CONFLICT");

                    assignment.StartedAtUtc = game.StartedAtUtc;
                    assignment.CountryCode = game.CountryCode;
                    await _context.SaveChangesAsync(cancellationToken);
                }

                await transaction.CommitAsync(cancellationToken);
                return await ReadBonusAsync(assignment, cachedPuzzle, cancellationToken);
            }
            catch
            {
                if (_context.Database.CurrentTransaction != null)
                    await transaction.RollbackAsync(cancellationToken);
                throw;
            }
        }

        public async Task<PuzzleSessionResponse> SubmitBonusMoveAsync(
            PuzzleMoveRequest request,
            int userId,
            CancellationToken cancellationToken = default)
        {
            if (string.IsNullOrWhiteSpace(request.Uci))
                throw new ArgumentException("INVALID_MOVE");

            var game = await FindBonusGameAsync(userId, cancellationToken);
            return await PlayAsync(GameSessionType.Bonus, game.Id, userId, null,
                MakeMove(request), cancellationToken, firstSnapshot: game);
        }

        public async Task<PuzzleSessionResponse> UseBonusHintAsync(
            int userId,
            CancellationToken cancellationToken = default,
            Guid? operationId = null,
            int? expectedMoveIndex = null)
        {
            var game = await FindBonusGameAsync(userId, cancellationToken);
            return await PlayAsync(GameSessionType.Bonus, game.Id, userId, null,
                MakeHint(operationId, expectedMoveIndex), cancellationToken, firstSnapshot: game);
        }

        public async Task<BonusPuzzleSubmitResponse> SubmitBonusAsync(
            int userId,
            CancellationToken cancellationToken = default)
        {
            var today = DateOnly.FromDateTime(DateTime.UtcNow);
            var game = await FindBonusGameOrNullAsync(userId, cancellationToken);
            if (game is null)
                return await PersistBonusAsync(userId, today, null, cancellationToken);

            for (var retry = 0; game.Status == GameSessionStatus.Active && retry < 8; retry++)
            {
                var now = DateTime.UtcNow;

                var puzzle = await GetCachedPuzzleAsync(
                    game.PuzzleId, cancellationToken);

                if (ApplyScoreDepletion(
                    game, puzzle,
                    GetScoreEvaluationTime(game, now)))
                {
                    var update = await _sessions.TryUpdateAsync(
                        game, game.Version);

                    if (update == GameSessionUpdateResult.Success)
                        break;

                    if (update is not (
                        GameSessionUpdateResult.VersionConflict or
                        GameSessionUpdateResult.InvalidStatus))
                    {
                        throw new AppException(
                            503, "GAME_SESSION_UNAVAILABLE");
                    }
                }
                else
                {
                    if (now < game.DeadlineUtc)
                        throw new AppException(
                            409, "BONUS_NOT_SOLVED");

                    if (await ExpireBonusAsync(game))
                        break;
                }

                game = await _sessions.GetAsync(GameSessionType.Bonus, game.Id)
                    ?? throw new AppException(409, "SESSION_NOT_FOUND");
            }

            if (game.Status == GameSessionStatus.Active)
                throw new AppException(409, "SESSION_VERSION_CONFLICT");

            return await PersistBonusGameAsync(game, cancellationToken);
        }

        private bool IsBonusTimeExpired(
            BonusPuzzleAssignment assignment,
            DateTime? currentTimeUtc = null)
        {
            if (!assignment.StartedAtUtc.HasValue)
                return false;

            if (assignment.CompletedAtUtc.HasValue)
            {
                return (
                    assignment.CompletedAtUtc.Value -
                    assignment.StartedAtUtc.Value
                ).TotalSeconds >= BonusDurationSeconds;
            }

            var now = currentTimeUtc ?? DateTime.UtcNow;

            return (
                now - assignment.StartedAtUtc.Value
            ).TotalSeconds >= BonusDurationSeconds;
        }

        private int GetBonusRemainingSeconds(
            BonusPuzzleAssignment assignment)
        {
            if (!assignment.StartedAtUtc.HasValue)
                return BonusDurationSeconds;

            if (assignment.IsCompleted ||
                assignment.CompletedAtUtc.HasValue)
                return 0;

            var elapsed = (
                DateTime.UtcNow - assignment.StartedAtUtc.Value
            ).TotalSeconds;

            return Math.Clamp(
                (int)Math.Ceiling(BonusDurationSeconds - elapsed),
                0,
                BonusDurationSeconds);
        }

        private BonusPuzzleResponse CreateBonusResponse(
            BonusPuzzleAssignment assignment, CachedPuzzle cachedPuzzle)
        {
            var moves = cachedPuzzle.Moves;

            var playedMoveCount = Math.Clamp(
                assignment.CurrentMoveIndex,
                0,
                moves.Length);

            var isExpired = !assignment.IsScoreDepleted && assignment.StartedAtUtc.HasValue &&
                            assignment.PuzzleAttempt == null &&
                            IsBonusTimeExpired(assignment);

            var hintMove = GetActiveHintMove(
                cachedPuzzle,
                assignment.CurrentMoveIndex,
                assignment.LastHintMoveIndex,
                !assignment.StartedAtUtc.HasValue ||
                assignment.IsCompleted ||
                assignment.IsScoreDepleted ||
                assignment.CompletedAtUtc.HasValue ||
                isExpired);

            return new BonusPuzzleResponse
            {
                IsEligible = true,
                HintSquare = hintMove?[..2],
                HintFromSquare = hintMove?[..2],
                HintToSquare = hintMove?.Substring(2, 2),
                IsCompleted = assignment.IsCompleted,
                IsExpired = isExpired,
                PuzzleId = assignment.PuzzleId,
                Fen = assignment.StartedAtUtc.HasValue
                    ? cachedPuzzle.Fen
                    : null,
                PlayedMoves = moves.Take(playedMoveCount).ToList(),
                CurrentMoveIndex = assignment.CurrentMoveIndex,
                WrongMoves = assignment.WrongMoves,
                UsedHint = assignment.UsedHint,
                HintCount = Math.Max(assignment.HintCount, assignment.UsedHint ? 1 : 0),
                IsScoreDepleted = assignment.IsScoreDepleted,
                CanUseHint = assignment.StartedAtUtc.HasValue &&
                    !assignment.IsCompleted &&
                    !assignment.IsScoreDepleted &&
                    !assignment.CompletedAtUtc.HasValue &&
                    !isExpired &&
                    assignment.CurrentMoveIndex < moves.Length &&
                    assignment.LastHintMoveIndex != assignment.CurrentMoveIndex,
                StartedAtUtc = assignment.StartedAtUtc,
                CompletedAtUtc = assignment.CompletedAtUtc,
                RemainingSeconds = GetBonusRemainingSeconds(assignment),
                RemainingScore = assignment.IsScoreDepleted || isExpired
                    ? 0m
                    : assignment.PuzzleAttempt?.Score,
                Score = assignment.IsScoreDepleted ? 0m : assignment.PuzzleAttempt?.Score
            };
        }

    }
}
