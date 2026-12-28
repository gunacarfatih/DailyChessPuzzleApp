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
    private static GameSessionOperation MakeMove(PuzzleMoveRequest request) => new()
    {
        OperationId = request.OperationId ?? Guid.NewGuid(),
        Type = GameSessionOperationType.Move,
        Move = request.Uci,
        ExpectedMoveIndex = request.ExpectedMoveIndex
    };

    private static GameSessionOperation MakeHint(Guid? operationId, int? expectedMoveIndex = null) => new()
    {
        OperationId = operationId ?? Guid.NewGuid(),
        Type = GameSessionOperationType.Hint,
        ExpectedMoveIndex = expectedMoveIndex
    };

    private async Task<PuzzleSessionResponse> PlayAsync(
        GameSessionType type, int sessionId, int? userId, string? clientId,
        GameSessionOperation operation, CancellationToken cancellationToken, GameSession? firstSnapshot = null)
    {
        var receivedAt = DateTime.UtcNow;
        clientId = NormalizeClientId(clientId);
        if (userId == null && clientId == null)
            throw new ArgumentException("CLIENT_ID_REQUIRED");

        try
        {
            var fingerprint = GameSessionOperationFingerprint.Create(operation);
            for (var retry = 0; retry < 8; retry++)
            {
                cancellationToken.ThrowIfCancellationRequested();
                // Bonus lookup has already read this snapshot. Conflicts always retry with a fresh version.
                var game = retry == 0 && firstSnapshot != null
                    ? firstSnapshot
                    : await _sessions.GetAsync(type, sessionId);
                if (game == null || game.UserId != userId || (userId == null && game.ClientId != clientId))
                    throw new AppException(404, "SESSION_NOT_FOUND");

                var record = await _sessions.GetOperationAsync(
                    type, sessionId, operation.OperationId,
                    userId, clientId);

                if (record != null)
                {
                    var replay = ReadReplay(record, fingerprint);

                    var latest = await _sessions.GetAsync(
                        type, sessionId);

                    if (latest == null)
                        throw new AppException(
                            503, "GAME_SESSION_UNAVAILABLE");

                    if (!latest.IsFinalized)
                    {
                        if (type == GameSessionType.Daily &&
                            (latest.IsSolved || latest.IsScoreDepleted))
                        {
                            await PersistDailyGameAsync(
                                latest, cancellationToken);
                        }
                        else if (type == GameSessionType.Bonus &&
                                 latest.IsScoreDepleted)
                        {
                            await PersistBonusGameAsync(
                                latest, cancellationToken);
                        }
                    }

                    return replay;
                }

                if (type == GameSessionType.Daily &&
                    !game.IsSolved &&
                    !game.IsScoreDepleted &&
                    game.Status != GameSessionStatus.Active)
                {
                    throw new AppException(404, "SESSION_NOT_FOUND");
                }

                var puzzle = await GetCachedPuzzleAsync(game.PuzzleId, cancellationToken);
                var hint = operation.Type == GameSessionOperationType.Hint;

                if (game.Status != GameSessionStatus.Active)
                {
                    if (type == GameSessionType.Bonus &&
                        game.IsScoreDepleted)
                    {
                        if (!game.IsFinalized)
                            await PersistBonusGameAsync(
                                game, cancellationToken);

                        return ToGameResponse(game, puzzle);
                    }

                    if (type == GameSessionType.Bonus)
                        throw new AppException(409, game.IsSolved
                            ? hint && !game.IsFinalized ? "BONUS_ALREADY_SOLVED" : "BONUS_ALREADY_COMPLETED"
                            : "BONUS_TIME_EXPIRED");

                    if ((game.IsSolved || game.IsScoreDepleted) && !game.IsFinalized)
                        await PersistDailyGameAsync(game, cancellationToken);
                    return ToGameResponse(game, puzzle);
                }



                if (ApplyScoreDepletion(
                    game, puzzle,
                    GetScoreEvaluationTime(game, receivedAt)))
                {
                    var depletionUpdate = await _sessions.TryUpdateAsync(
                        game, game.Version);

                    if (depletionUpdate == GameSessionUpdateResult.Success)
                    {
                        if (type == GameSessionType.Daily)
                            await PersistDailyGameAsync(game, cancellationToken);
                        else
                            await PersistBonusGameAsync(game, cancellationToken);

                        return ToGameResponse(game, puzzle);
                    }

                    if (depletionUpdate is GameSessionUpdateResult.VersionConflict
                        or GameSessionUpdateResult.InvalidStatus)
                        continue;

                    throw new AppException(503, "GAME_SESSION_UNAVAILABLE");
                }

                if (type == GameSessionType.Bonus && receivedAt >= game.DeadlineUtc)
                {
                    if (await ExpireBonusAsync(game))
                    {
                        await PersistBonusGameAsync(game, cancellationToken);
                        throw new AppException(409, "BONUS_TIME_EXPIRED");
                    }
                    continue;
                }

                if (hint &&
                    operation.ExpectedMoveIndex != game.CurrentMoveIndex)
                {
                    throw new AppException(409, "INVALID_MOVE_INDEX");
                }

                string? hintSquare = null;
                if (!hint && operation.ExpectedMoveIndex > game.CurrentMoveIndex)
                    throw new AppException(409, "INVALID_MOVE_INDEX");

                if (hint || operation.ExpectedMoveIndex == null || operation.ExpectedMoveIndex == game.CurrentMoveIndex)
                {
                    EnsureMoveAllowed(game.NextMoveAllowedAtUtc, receivedAt);
                    if (puzzle.Moves.Length < 2 || game.CurrentMoveIndex >= puzzle.Moves.Length)
                        throw new AppException(500, "PUZZLE_MOVES_INVALID");

                    var processingStarted = Stopwatch.GetTimestamp();
                    if (hint)
                    {
                        if (!game.CanUseHint)
                            throw new AppException(409, "HINT_ALREADY_USED");

                        var expected = puzzle.Moves[game.CurrentMoveIndex];

                        if (expected.Length < 4)
                            throw new AppException(500, "PUZZLE_MOVES_INVALID");

                        hintSquare = expected[..2];

                        game.HintCount++;
                        game.LastHintMoveIndex = game.CurrentMoveIndex;
                        game.UsedHint = true;
                    }
                    else if (!_moveValidator.IsCorrectMove(puzzle.Moves, game.CurrentMoveIndex, operation.Move!))
                    {
                        game.WrongMoves++;
                    }
                    else
                    {
                        game.CurrentMoveIndex = Math.Min(game.CurrentMoveIndex + 2, puzzle.Moves.Length);
                        if (game.CurrentMoveIndex == puzzle.Moves.Length)
                        {
                            game.Status = GameSessionStatus.Solved;
                            game.CompletedAtUtc = receivedAt < game.StartedAtUtc ? game.StartedAtUtc : receivedAt;
                            game.TotalElapsedMilliseconds =
                                (game.CompletedAtUtc.Value - game.StartedAtUtc).Ticks / TimeSpan.TicksPerMillisecond;

                            if (type == GameSessionType.Daily)
                            {
                                var scoringSession = new PuzzleGameSession { StartedAtUtc = game.StartedAtUtc };
                                ApplyDailyProgress(scoringSession, game);
                                game.CompletedScore = CalculateDailySessionScore(scoringSession, puzzle);
                                game.AnimationCompensationMilliseconds = scoringSession.AnimationCompensationMilliseconds;
                                game.AdjustedElapsedMilliseconds = scoringSession.AdjustedElapsedMilliseconds;
                            }
                        }
                        else
                        {
                            game.ServerCompensationMilliseconds =
                                AddServerCompensation(game.ServerCompensationMilliseconds, processingStarted);
                            game.CompensatedOpponentMoves++;
                            game.NextMoveAllowedAtUtc = DateTime.UtcNow
                                .AddMilliseconds(_scoringSettings.OpponentAnimationCompensationMilliseconds);
                        }
                    }
                }

                if (ApplyScoreDepletion(game, puzzle, receivedAt))
                {
                    hintSquare = null;
                }

                var response = ToGameResponse(game, puzzle, hintSquare);
                var update = await _sessions.TryApplyOperationAsync(game, game.Version, operation,
                    JsonSerializer.Serialize(response, GameResponseJson));
                switch (update.Result)
                {
                    case GameSessionUpdateResult.Success:
                        if (type == GameSessionType.Daily &&
                            (game.IsSolved || game.IsScoreDepleted))
                        {
                            await PersistDailyGameAsync(
                                game, cancellationToken);
                        }
                        else if (type == GameSessionType.Bonus &&
                                 game.IsScoreDepleted)
                        {
                            await PersistBonusGameAsync(
                                game, cancellationToken);
                        }

                        return response;
                    case GameSessionUpdateResult.AlreadyProcessed:
                        // Reload the authoritative session so a solving replay also retries finalization.
                        continue;
                    case GameSessionUpdateResult.VersionConflict:
                    case GameSessionUpdateResult.InvalidStatus:
                        continue;
                    case GameSessionUpdateResult.OperationConflict:
                        throw new AppException(409, "OPERATION_FINGERPRINT_CONFLICT");
                    case GameSessionUpdateResult.NotFound:
                        throw new AppException(404, "SESSION_NOT_FOUND");
                    case GameSessionUpdateResult.OperationLimitExceeded:
                        throw new AppException(429, "SESSION_OPERATION_LIMIT");
                    default:
                        throw new AppException(500, "SESSION_UPDATE_FAILED");
                }
            }
            throw new AppException(409, "SESSION_VERSION_CONFLICT");
        }
        catch (Exception ex) when (ex is RedisException or RedisTimeoutException)
        {
            _logger.LogWarning(ex, "Redis game session operation failed for {Type}/{SessionId}", type, sessionId);
            throw new AppException(503, "GAME_SESSION_UNAVAILABLE");
        }
    }

    private static PuzzleSessionResponse ReadReplay(GameSessionOperationRecord record, string fingerprint)
    {
        if (record.RequestFingerprint != fingerprint)
            throw new AppException(409, "OPERATION_FINGERPRINT_CONFLICT");

        return JsonSerializer.Deserialize<PuzzleSessionResponse>(record.ResponseJson, GameResponseJson)
            ?? throw new AppException(500, "SESSION_RESPONSE_INVALID");
    }

    private PuzzleSessionResponse ToGameResponse(
        GameSession game,
        CachedPuzzle puzzle,
        string? hint = null)
    {
        PuzzleSessionResponse response;

        if (game.Type == GameSessionType.Daily)
        {
            var session = new PuzzleGameSession
            {
                Id = game.Id,
                PuzzleId = game.PuzzleId,
                StartedAtUtc = game.StartedAtUtc
            };

            ApplyDailyProgress(session, game);

            response = ToSessionResponse(
                session, puzzle, hint, game.CompletedScore);
        }
        else
        {
            var assignment = new BonusPuzzleAssignment
            {
                PuzzleId = game.PuzzleId
            };

            ApplyBonusProgress(assignment, game);

            assignment.IsCompleted =
                game.IsFinalized || game.IsScoreDepleted;

            response = ToBonusSessionResponse(
                assignment, puzzle, hint);
        }

        response.CanUseHint = game.CanUseHint &&
            !game.IsScoreDepleted &&
            game.CurrentMoveIndex < puzzle.Moves.Length;

        response.RemainingScore = game.IsScoreDepleted
            ? 0m
            : game.Status == GameSessionStatus.Active
                ? CalculateActiveGameScore(
                    game, puzzle, DateTime.UtcNow).RemainingScore
                : game.CompletedScore;

        if (game.IsScoreDepleted)
        {
            response.Score = 0m;
            response.IsSolved = false;
            response.IsCompleted = true;
            response.CanUseHint = false;
            response.HintSquare = null;
            response.HintFromSquare = null;
            response.HintToSquare = null;
        }

        return response;
    }

}
