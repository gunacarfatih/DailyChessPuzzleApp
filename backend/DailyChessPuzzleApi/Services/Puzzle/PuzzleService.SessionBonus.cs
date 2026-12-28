using System.Diagnostics;
using System.Text.Json;
using DailyChessPuzzleApi.DTOs;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Services.Games;
using Microsoft.EntityFrameworkCore;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services;

public partial class PuzzleService
{
    private async Task<GameSession> FindBonusGameAsync(int userId, CancellationToken cancellationToken) =>
        await FindBonusGameOrNullAsync(userId, cancellationToken)
        ?? throw new AppException(409, "BONUS_NOT_STARTED");

    private async Task<GameSession?> FindBonusGameOrNullAsync(int userId, CancellationToken cancellationToken)
    {
        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var lookupId = await _sessions.GetBonusSessionIdAsync(userId, today);
        if (lookupId.HasValue)
        {
            var fromRedis = await _sessions.GetAsync(GameSessionType.Bonus, lookupId.Value);
            if (fromRedis?.UserId == userId && fromRedis.PuzzleDate == today)
                return fromRedis;
        }

        var assignment = await _context.BonusPuzzleAssignments.AsNoTracking()
            .Where(assignment => assignment.UserId == userId && assignment.PuzzleDate == today)
            .Select(assignment => new { assignment.Id, assignment.StartedAtUtc })
            .SingleOrDefaultAsync(cancellationToken);
        if (assignment == null)
            throw new KeyNotFoundException("BONUS_NOT_FOUND");
        if (assignment.StartedAtUtc == null)
            return null;

        var game = await _sessions.GetAsync(GameSessionType.Bonus, assignment.Id);
        if (game?.UserId != userId || game.PuzzleDate != today)
            return null;
        await _sessions.RememberBonusSessionAsync(game);
        return game;
    }

    private async Task<BonusPuzzleResponse> ReadBonusAsync(
        BonusPuzzleAssignment assignment,
        CachedPuzzle puzzle,
        CancellationToken cancellationToken = default)
    {
        if (assignment.IsCompleted || assignment.StartedAtUtc == null)
            return CreateBonusResponse(assignment, puzzle);

        for (var retry = 0; retry < 8; retry++)
        {
            cancellationToken.ThrowIfCancellationRequested();

            var game = await _sessions.GetAsync(
                GameSessionType.Bonus, assignment.Id);

            if (game == null ||
                game.UserId != assignment.UserId ||
                game.PuzzleId != assignment.PuzzleId ||
                game.PuzzleDate != assignment.PuzzleDate)
            {
                throw new AppException(409, "SESSION_NOT_FOUND");
            }

            var now = DateTime.UtcNow;
            decimal? remainingScore = null;

            if (game.Status == GameSessionStatus.Active)
            {
                var scoreTime = game.DeadlineUtc.HasValue &&
                    now >= game.DeadlineUtc.Value
                    ? game.DeadlineUtc.Value.AddMilliseconds(-1)
                    : now;

                if (ApplyScoreDepletion(game, puzzle, scoreTime))
                {
                    var update = await _sessions.TryUpdateAsync(
                        game, game.Version);

                    if (update is GameSessionUpdateResult.VersionConflict
                        or GameSessionUpdateResult.InvalidStatus)
                    {
                        continue;
                    }

                    if (update != GameSessionUpdateResult.Success)
                        throw new AppException(
                            503, "GAME_SESSION_UNAVAILABLE");
                }
                else if (game.DeadlineUtc.HasValue &&
                         now >= game.DeadlineUtc.Value)
                {
                    if (!await ExpireBonusAsync(game))
                        continue;
                }
                else
                {
                    remainingScore = CalculateActiveGameScore(
                        game, puzzle, now).RemainingScore;
                }
            }

            var view = new BonusPuzzleAssignment
            {
                PuzzleId = assignment.PuzzleId
            };

            ApplyBonusProgress(view, game);

            if (game.Status != GameSessionStatus.Active)
            {
                var result = await PersistBonusGameAsync(
                    game, cancellationToken);

                view.IsCompleted = true;

                var completedResponse = CreateBonusResponse(view, puzzle);

                completedResponse.Score = result.Score;
                completedResponse.RemainingScore = result.Score;
                completedResponse.CanUseHint = false;
                completedResponse.IsExpired =
                    !game.IsSolved && !game.IsScoreDepleted;

                return completedResponse;
            }

            await _sessions.RememberBonusSessionAsync(game);

            var response = CreateBonusResponse(view, puzzle);

            response.RemainingScore = remainingScore;

            return response;
        }

        throw new AppException(409, "SESSION_VERSION_CONFLICT");
    }


    private async Task<bool> ExpireBonusAsync(GameSession game)
    {
        game.Status = GameSessionStatus.Expired;
        game.TotalElapsedMilliseconds = (long)(game.DeadlineUtc!.Value - game.StartedAtUtc).TotalMilliseconds;
        var update = await _sessions.TryUpdateAsync(game, game.Version);
        return update switch
        {
            GameSessionUpdateResult.Success => true,
            GameSessionUpdateResult.VersionConflict or GameSessionUpdateResult.InvalidStatus => false,
            GameSessionUpdateResult.NotFound => throw new AppException(404, "SESSION_NOT_FOUND"),
            _ => throw new AppException(503, "GAME_SESSION_UNAVAILABLE")
        };
    }

}
