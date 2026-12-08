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

    internal async Task RecoverGameAsync(
        GameSession game,
        CancellationToken cancellationToken)
    {
        try
        {
            if (game.Status == GameSessionStatus.Active)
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

                    if (update != GameSessionUpdateResult.Success)
                        return;
                }
                else if (game.Type == GameSessionType.Bonus &&
                         now >= game.DeadlineUtc)
                {
                    if (!await ExpireBonusAsync(game))
                        return;
                }
                else
                {
                    return;
                }
            }

            if (game.Type == GameSessionType.Daily)
            {
                await PersistDailyGameAsync(
                    game, cancellationToken);
            }
            else if (game.IsScoreDepleted ||
                     !game.IsSolved ||
                     game.Status == GameSessionStatus.PendingFinalization ||
                     DateTime.UtcNow >= game.DeadlineUtc)
            {
                await PersistBonusGameAsync(
                    game, cancellationToken);
            }
        }
        catch (AppException exception)
            when (exception.ErrorCode == "INVALID_ACCESS_TOKEN")
        {
            var current = await _sessions.GetAsync(
                game.Type, game.Id);

            if (current != null)
                await MarkFinalizedAsync(
                    await BeginFinalizationAsync(current));
        }
    }

    private async Task<GameSession> BeginFinalizationAsync(GameSession game)
    {
        while (game.Status is GameSessionStatus.Solved or GameSessionStatus.Expired)
        {
            game.Status = GameSessionStatus.PendingFinalization;
            var result = await _sessions.TryUpdateAsync(game, game.Version);
            if (result == GameSessionUpdateResult.Success)
                return game;
            if (result != GameSessionUpdateResult.VersionConflict && result != GameSessionUpdateResult.InvalidStatus)
                throw new AppException(503, "GAME_SESSION_UNAVAILABLE");

            game = await _sessions.GetAsync(game.Type, game.Id)
                ?? throw new AppException(503, "GAME_SESSION_UNAVAILABLE");
        }

        if (game.Status is not (GameSessionStatus.PendingFinalization or GameSessionStatus.Finalized))
            throw new AppException(409, "SESSION_NOT_COMPLETED");
        return game;
    }

    private async Task MarkFinalizedAsync(GameSession game)
    {
        if (game.IsFinalized)
            return;

        game.Status = GameSessionStatus.Finalized;
        var result = await _sessions.TryUpdateAsync(game, game.Version);
        if (result == GameSessionUpdateResult.Success)
            return;

        var latest = await _sessions.GetAsync(game.Type, game.Id);
        if (latest?.IsFinalized != true)
            throw new AppException(503, "GAME_SESSION_UNAVAILABLE");
    }

    private async Task PersistDailyGameAsync(GameSession game, CancellationToken cancellationToken)
    {
        game = await BeginFinalizationAsync(game);
        if (game.IsFinalized)
            return;

        await using (var transaction = await _context.Database.BeginTransactionAsync(cancellationToken))
        {
            var session = await GetLockedDailySessionAsync(game.Id, game.UserId, game.ClientId, cancellationToken);
            var outboxCreated = false;
            if (session != null && !session.IsCompleted)
            {
                if (session.PuzzleId != game.PuzzleId || session.PuzzleDate != game.PuzzleDate)
                    throw new AppException(409, "SESSION_CONFLICT");

                ApplyDailyProgress(session, game);
                if (game.IsSolved || game.IsScoreDepleted)
                {
                    var puzzle = await GetCachedPuzzleAsync(session.PuzzleId, cancellationToken);
                    (_, outboxCreated) = await FinalizeDailySessionAsync(session, puzzle, session.PuzzleDate, cancellationToken);
                    if (outboxCreated && !session.IsScoreDepleted && session.CompletedScore > 0m && session.UserId.HasValue && session.WrongMoves == 0 && !session.UsedHint)
                        await TryCreateBonusAssignmentAsync(session.UserId.Value, session.PuzzleId, session.PuzzleDate, cancellationToken);
                }
                else
                {
                    session.IsCompleted = true;
                    await _context.SaveChangesAsync(cancellationToken);
                }
            }

            await transaction.CommitAsync(cancellationToken);
            if (outboxCreated)
                _outboxSignal?.Notify();
        }

        await MarkFinalizedAsync(game);
    }

    private async Task<BonusPuzzleSubmitResponse> PersistBonusGameAsync(GameSession game, CancellationToken cancellationToken)
    {
        game = await BeginFinalizationAsync(game);
        var response = await PersistBonusAsync(game.UserId!.Value, game.PuzzleDate, game, cancellationToken);
        await MarkFinalizedAsync(game);
        return response;
    }

    private static void ApplyDailyProgress(PuzzleGameSession session, GameSession game)
    {
        session.CurrentMoveIndex = game.CurrentMoveIndex;
        session.WrongMoves = game.WrongMoves;
        session.UsedHint = game.UsedHint;
        session.HintCount = game.HintCount;
        session.IsScoreDepleted = game.IsScoreDepleted;
        session.LastHintMoveIndex = game.LastHintMoveIndex;
        session.CompletedAtUtc = game.CompletedAtUtc;
        session.IsCompleted = game.IsSolved || game.IsScoreDepleted;
        session.CompensatedOpponentMoves = game.CompensatedOpponentMoves;
        session.ServerCompensationMilliseconds = game.ServerCompensationMilliseconds;
        session.NextMoveAllowedAtUtc = game.NextMoveAllowedAtUtc;
        session.TotalElapsedMilliseconds = game.TotalElapsedMilliseconds;
        session.AnimationCompensationMilliseconds = game.AnimationCompensationMilliseconds;
        session.AdjustedElapsedMilliseconds = game.AdjustedElapsedMilliseconds;
        session.CompletedScore = game.CompletedScore;
    }

    private static void ApplyBonusProgress(BonusPuzzleAssignment assignment, GameSession game)
    {
        assignment.CountryCode = game.CountryCode;
        assignment.StartedAtUtc = game.StartedAtUtc;
        assignment.CurrentMoveIndex = game.CurrentMoveIndex;
        assignment.WrongMoves = game.WrongMoves;
        assignment.UsedHint = game.UsedHint;
        assignment.HintCount = game.HintCount;
        assignment.IsScoreDepleted = game.IsScoreDepleted;
        assignment.LastHintMoveIndex = game.LastHintMoveIndex;
        assignment.CompletedAtUtc = game.CompletedAtUtc;
        assignment.CompensatedOpponentMoves = game.CompensatedOpponentMoves;
        assignment.ServerCompensationMilliseconds = game.ServerCompensationMilliseconds;
        assignment.NextMoveAllowedAtUtc = game.NextMoveAllowedAtUtc;
        assignment.TotalElapsedMilliseconds = game.TotalElapsedMilliseconds;
        assignment.AnimationCompensationMilliseconds = game.AnimationCompensationMilliseconds;
        assignment.AdjustedElapsedMilliseconds = game.AdjustedElapsedMilliseconds;
    }
}
