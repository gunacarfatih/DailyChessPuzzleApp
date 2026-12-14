using System.Text.Json;
using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class BattleService
{
    public async Task<BattleSessionResponse> ApplyAsync(
        int userId,
        Guid matchId,
        BattleActionRequest request,
        CancellationToken cancellationToken = default)
    {
        BattleActionValidator.Validate(request);

        var fingerprint =
            BattleOperationFingerprint.Create(
                userId, request);

        for (var attempt = 0;
            attempt < MaximumRetries;
            attempt++)
        {
            var session = await GetOwnedAsync(
                userId,
                matchId,
                cancellationToken);

            var previous = await store.GetOperationAsync(
                matchId,
                request.OperationId,
                cancellationToken);

            if (previous is not null)
            {
                return Replay(
                    previous,
                    userId,
                    fingerprint);
            }

            var now = DateTime.UtcNow;

            if (completion.TryComplete(session, now))
            {
                var version = session.Version++;

                var completed = await store.TryUpdateAsync(
                    session,
                    version,
                    cancellationToken: cancellationToken);

                if (completed.Result ==
                    BattleUpdateResult.VersionConflict)
                {
                    continue;
                }

                if (completed.Result !=
                    BattleUpdateResult.Success)
                {
                    throw StoreException(completed.Result);
                }

                return await responses.CreateAsync(
                    session,
                    userId,
                    cancellationToken: cancellationToken);
            }

            if (session.Status != BattleMatchStatus.Active ||
                session.IsFinalized)
            {
                throw new AppException(
                    409, "BATTLE_INVALID_STATUS");
            }

            var player = engine.GetPlayer(
                session, userId);

            if (request.Version != player.ActionVersion)
            {
                throw new AppException(
                    409, "BATTLE_PLAYER_STATE_CONFLICT");
            }

            if (!player.IsConnected ||
                player.IsForfeited ||
                !await heartbeats.IsConnectedAsync(
                    matchId,
                    userId,
                    cancellationToken))
            {
                throw new AppException(
                    409, "BATTLE_PLAYER_NOT_CONNECTED");
            }

            if (request.Action != BattleActionType.Forfeit)
            {
                if (player.IsPuzzleSequenceExhausted)
                {
                    throw new AppException(
                        409, "BATTLE_PUZZLE_POOL_EXHAUSTED");
                }

                var entry = engine.GetCurrentPuzzle(
                    session, player);

                if (entry.PuzzleId != request.PuzzleId ||
                    player.PuzzlePosition !=
                        request.PuzzlePosition ||
                    player.CurrentMoveIndex !=
                        request.CurrentMoveIndex)
                {
                    throw new AppException(
                        409, "BATTLE_PLAYER_STATE_CONFLICT");
                }
            }

            bool? isCorrect = null;
            var puzzleSolved = false;
            string? opponentMove = null;
            var previousScore = player.Score;

            switch (request.Action)
            {
                case BattleActionType.Move:
                {
                    var puzzle = await puzzleCache.GetAsync(
                        request.PuzzleId,
                        cancellationToken);

                    if (puzzle is null ||
                        !puzzle.IsActive)
                    {
                        throw new AppException(
                            409, "BATTLE_PUZZLE_UNAVAILABLE");
                    }

                    var moveResult = engine.ApplyMove(
                        session,
                        userId,
                        puzzle,
                        request.Move!.Trim().ToLowerInvariant(),
                        now);

                    isCorrect = moveResult.IsCorrect;
                    puzzleSolved = moveResult.PuzzleSolved;
                    opponentMove = moveResult.OpponentMove;

                    if (puzzleSolved)
                    {
                        await sequence.EnsurePuzzleAsync(
                            session,
                            player,
                            DateOnly.FromDateTime(now),
                            cancellationToken);
                    }

                    break;
                }

                case BattleActionType.Skip:
                {
                    engine.ApplySkip(
                        session, userId, now);

                    await sequence.EnsurePuzzleAsync(
                        session,
                        player,
                        DateOnly.FromDateTime(now),
                        cancellationToken);

                    break;
                }

                case BattleActionType.Forfeit:
                {
                    engine.ApplyForfeit(
                        session, userId, now);

                    break;
                }

                default:
                    throw new AppException(
                        400, "BATTLE_INVALID_ACTION");
            }

            player.ActionVersion++;

            completion.TryComplete(session, now);

            var expectedVersion = session.Version++;

            var response = await responses.CreateAsync(
                session,
                userId,
                isCorrect,
                puzzleSolved,
                opponentMove,
                player.Score - previousScore,
                cancellationToken);

            var operation = new BattleOperationRecord(
                request.OperationId,
                userId,
                fingerprint,
                session.Version,
                JsonSerializer.Serialize(response, Json));

            var result = await store.TryUpdateAsync(
                session,
                expectedVersion,
                operation,
                cancellationToken);

            switch (result.Result)
            {
                case BattleUpdateResult.Success:
                    await notifications.PublishAsync(
                        session,
                        cancellationToken);

                    return response;

                case BattleUpdateResult.AlreadyProcessed:
                    return Replay(
                        result.Operation!,
                        userId,
                        fingerprint);

                case BattleUpdateResult.VersionConflict:
                    continue;

                case BattleUpdateResult.TimeExpired:
                    return await GetAsync(
                        userId,
                        matchId,
                        cancellationToken);

                default:
                    throw StoreException(result.Result);
            }
        }

        throw new AppException(
            409, "BATTLE_VERSION_CONFLICT");
    }

    private static BattleSessionResponse Replay(
        BattleOperationRecord operation,
        int userId,
        string fingerprint)
    {
        if (operation.UserId != userId ||
            !string.Equals(
                operation.Fingerprint,
                fingerprint,
                StringComparison.Ordinal))
        {
            throw new AppException(
                409, "BATTLE_OPERATION_CONFLICT");
        }

        return JsonSerializer
            .Deserialize<BattleSessionResponse>(
                operation.ResponseJson, Json)
            ?? throw new AppException(
                500, "BATTLE_INVALID_OPERATION_RESPONSE");
    }
}