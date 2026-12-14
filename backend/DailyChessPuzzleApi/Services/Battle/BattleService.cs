using System.Text.Json;
using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Games;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class BattleService(
    IBattleSessionStore store,
    BattleGameEngine engine,
    BattlePuzzleSequenceService sequence,
    BattleCompletionService completion,
    BattleResponseFactory responses,
    IPuzzleCacheService puzzleCache,
    IBattleHeartbeatStore heartbeats,
    IBattleNotificationPublisher notifications)
    : IBattleService
{
    private const int MaximumRetries = 8;

    private static readonly JsonSerializerOptions Json =
        new(JsonSerializerDefaults.Web);

    public async Task<BattleSessionResponse?> GetActiveAsync(
        int userId,
        CancellationToken cancellationToken = default)
    {
        var session = await store.GetActiveAsync(
            userId,
            cancellationToken);

        if (session is null)
            return null;

        return await GetAsync(
            userId,
            session.Id,
            cancellationToken);
    }

    public async Task<BattleSessionResponse> GetAsync(
        int userId,
        Guid matchId,
        CancellationToken cancellationToken = default)
    {
        for (var attempt = 0;
            attempt < MaximumRetries;
            attempt++)
        {
            var session = await GetOwnedAsync(
                userId,
                matchId,
                cancellationToken);

            if (!completion.TryComplete(
                session,
                DateTime.UtcNow))
            {
                return await responses.CreateAsync(
                    session,
                    userId,
                    cancellationToken: cancellationToken);
            }

            var expectedVersion = session.Version++;

            var result = await store.TryUpdateAsync(
                session,
                expectedVersion,
                cancellationToken: cancellationToken);

            if (result.Result == BattleUpdateResult.Success)
            {
                await notifications.PublishAsync(
                    session,
                    cancellationToken);

                return await responses.CreateAsync(
                    session,
                    userId,
                    cancellationToken: cancellationToken);
            }

            if (result.Result !=
                BattleUpdateResult.VersionConflict)
            {
                throw StoreException(result.Result);
            }
        }

        throw new AppException(
            409, "BATTLE_VERSION_CONFLICT");
    }

    private async Task<BattleSession> GetOwnedAsync(
        int userId,
        Guid matchId,
        CancellationToken cancellationToken)
    {
        var session = await store.GetAsync(
            matchId,
            cancellationToken);

        if (session is null ||
            (session.PlayerA.UserId != userId &&
             session.PlayerB.UserId != userId))
        {
            throw new AppException(
                404, "BATTLE_MATCH_NOT_FOUND");
        }

        return session;
    }

    private static AppException StoreException(
        BattleUpdateResult result)
    {
        return result switch
        {
            BattleUpdateResult.NotFound =>
                new AppException(
                    404, "BATTLE_MATCH_NOT_FOUND"),

            BattleUpdateResult.TimeExpired =>
                new AppException(
                    409, "BATTLE_TIME_EXPIRED"),

            BattleUpdateResult.OperationConflict =>
                new AppException(
                    409, "BATTLE_OPERATION_CONFLICT"),

            BattleUpdateResult.OperationLimitExceeded =>
                new AppException(
                    429, "BATTLE_OPERATION_LIMIT_EXCEEDED"),

            BattleUpdateResult.OperationResponseTooLarge =>
                new AppException(
                    500, "BATTLE_RESPONSE_TOO_LARGE"),

            BattleUpdateResult.InvalidStatus =>
                new AppException(
                    409, "BATTLE_INVALID_STATUS"),

            _ => new AppException(
                409, "BATTLE_VERSION_CONFLICT")
        };
    }
}