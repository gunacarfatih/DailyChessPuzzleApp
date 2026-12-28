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
    private static readonly JsonSerializerOptions GameResponseJson = new(JsonSerializerDefaults.Web);

    private Task<bool> HasDailyAttemptAsync(int userId, PuzzleGameSession session, CancellationToken token) =>
        _context.PuzzleAttempts.AnyAsync(a => a.UserId == userId && a.PlayedOn == session.PuzzleDate
            && a.PuzzleId == session.PuzzleId, token);

    public async Task ResetDailyAsync(int sessionId, int? userId, string? clientId, CancellationToken cancellationToken = default)
    {
        clientId = NormalizeClientId(clientId);
        if (!userId.HasValue && clientId == null)
            throw new ArgumentException("CLIENT_ID_REQUIRED");

        var session = await _context.PuzzleGameSessions.AsNoTracking()
            .SingleOrDefaultAsync(s => s.Id == sessionId && s.UserId == userId
                && (userId != null || s.ClientId == clientId), cancellationToken)
            ?? throw new AppException(404, "SESSION_NOT_FOUND");
        if (userId.HasValue && !await HasDailyAttemptAsync(userId.Value, session, cancellationToken))
            throw new AppException(403, "FORBIDDEN");
        if (session.IsCompleted)
            return;

        // Expiration and a solving move compete on the same Redis version.
        // Terminal snapshots use the existing durable finalization queue.
        try
        {
            for (var retry = 0; retry < 8; retry++)
            {
                cancellationToken.ThrowIfCancellationRequested();
                var game = await _sessions.GetAsync(GameSessionType.Daily, sessionId);
                if (game == null)
                    return; // Start retires this orphan before allocating a new ID.
                if (game.Status == GameSessionStatus.Active)
                {
                    var puzzle = await GetCachedPuzzleAsync(
                        game.PuzzleId, cancellationToken);

                    if (!ApplyScoreDepletion(
                        game, puzzle, DateTime.UtcNow))
                    {
                        game.Status = GameSessionStatus.Expired;
                    }
                    var update = await _sessions.TryUpdateAsync(game, game.Version);
                    if (update != GameSessionUpdateResult.Success)
                        continue;
                }
                await PersistDailyGameAsync(game, cancellationToken);
                return;
            }
            throw new AppException(409, "SESSION_VERSION_CONFLICT");
        }
        catch (RedisException)
        {
            throw new AppException(503, "GAME_SESSION_UNAVAILABLE");
        }
        catch (RedisTimeoutException)
        {
            throw new AppException(503, "GAME_SESSION_UNAVAILABLE");
        }
    }

    public async Task<PuzzleSessionResponse> GetSessionStatusAsync(
        int sessionId,
        int? userId,
        string? clientId,
        CancellationToken cancellationToken = default)
    {
        clientId = NormalizeClientId(clientId);

        if (!userId.HasValue && clientId == null)
            throw new ArgumentException("CLIENT_ID_REQUIRED");

        try
        {
            for (var retry = 0; retry < 8; retry++)
            {
                cancellationToken.ThrowIfCancellationRequested();

                var game = await _sessions.GetAsync(
                    GameSessionType.Daily, sessionId);

                if (game == null ||
                    game.UserId != userId ||
                    (userId == null && game.ClientId != clientId))
                {
                    throw new AppException(404, "SESSION_NOT_FOUND");
                }

                var puzzle = await GetCachedPuzzleAsync(
                    game.PuzzleId, cancellationToken);

                if (game.Status == GameSessionStatus.Active)
                {
                    var now = DateTime.UtcNow;

                    if (ApplyScoreDepletion(game, puzzle, now))
                    {
                        var update = await _sessions.TryUpdateAsync(
                            game, game.Version);

                        if (update is GameSessionUpdateResult.VersionConflict
                            or GameSessionUpdateResult.InvalidStatus)
                        {
                            continue;
                        }

                        if (update != GameSessionUpdateResult.Success)
                            throw new AppException(503, "GAME_SESSION_UNAVAILABLE");
                    }
                }

                if (game.IsSolved || game.IsScoreDepleted)
                {
                    if (!game.IsFinalized)
                        await PersistDailyGameAsync(game, cancellationToken);
                }
                else if (game.Status != GameSessionStatus.Active)
                {
                    throw new AppException(404, "SESSION_NOT_FOUND");
                }

                var response = ToGameResponse(game, puzzle);

                response.RemainingScore =
                    game.Status == GameSessionStatus.Active
                        ? CalculateActiveGameScore(
                            game, puzzle, DateTime.UtcNow).RemainingScore
                        : game.CompletedScore;

                return response;
            }

            throw new AppException(409, "SESSION_VERSION_CONFLICT");
        }
        catch (Exception ex) when (
            ex is RedisException or RedisTimeoutException)
        {
            throw new AppException(503, "GAME_SESSION_UNAVAILABLE");
        }
    }

}
