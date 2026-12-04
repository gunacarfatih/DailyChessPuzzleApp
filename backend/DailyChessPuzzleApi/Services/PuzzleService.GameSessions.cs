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
                    game.Status = GameSessionStatus.Expired;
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

    private static GameSessionOperation MakeMove(PuzzleMoveRequest request) => new()
    {
        OperationId = request.OperationId ?? Guid.NewGuid(),
        Type = GameSessionOperationType.Move,
        Move = request.Uci,
        ExpectedMoveIndex = request.ExpectedMoveIndex
    };

    private static GameSessionOperation MakeHint(Guid? operationId) => new()
    {
        OperationId = operationId ?? Guid.NewGuid(),
        Type = GameSessionOperationType.Hint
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

                if (type == GameSessionType.Daily && !game.IsSolved && game.Status != GameSessionStatus.Active)
                    throw new AppException(404, "SESSION_NOT_FOUND");

                var record = await _sessions.GetOperationAsync(type, sessionId, operation.OperationId, userId, clientId);
                if (record != null)
                {
                    var replay = ReadReplay(record, fingerprint);
                    if (type == GameSessionType.Daily && replay.IsSolved && !game.IsFinalized)
                    {
                        // The replay can be newer than the session snapshot read above.
                        var solved = game.IsSolved ? game : await _sessions.GetAsync(type, sessionId);
                        if (solved == null)
                            throw new AppException(503, "GAME_SESSION_UNAVAILABLE");
                        await PersistDailyGameAsync(solved, cancellationToken);
                    }
                    return replay;
                }

                var puzzle = await GetCachedPuzzleAsync(game.PuzzleId, cancellationToken);
                var hint = operation.Type == GameSessionOperationType.Hint;

                if (game.Status != GameSessionStatus.Active)
                {
                    if (type == GameSessionType.Bonus)
                        throw new AppException(409, game.IsSolved
                            ? hint && !game.IsFinalized ? "BONUS_ALREADY_SOLVED" : "BONUS_ALREADY_COMPLETED"
                            : "BONUS_TIME_EXPIRED");

                    if (game.IsSolved && !game.IsFinalized)
                        await PersistDailyGameAsync(game, cancellationToken);
                    return ToGameResponse(game, puzzle);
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
                        var expected = puzzle.Moves[game.CurrentMoveIndex];
                        if (expected.Length >= 4)
                            hintSquare = expected[..2];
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

                var response = ToGameResponse(game, puzzle, hintSquare);
                var update = await _sessions.TryApplyOperationAsync(game, game.Version, operation,
                    JsonSerializer.Serialize(response, GameResponseJson));
                switch (update.Result)
                {
                    case GameSessionUpdateResult.Success:
                        if (type == GameSessionType.Daily && game.IsSolved)
                            await PersistDailyGameAsync(game, cancellationToken);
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

    private PuzzleSessionResponse ToGameResponse(GameSession game, CachedPuzzle puzzle, string? hint = null)
    {
        if (game.Type == GameSessionType.Daily)
        {
            var session = new PuzzleGameSession
            {
                Id = game.Id,
                PuzzleId = game.PuzzleId,
                StartedAtUtc = game.StartedAtUtc
            };
            ApplyDailyProgress(session, game);
            return ToSessionResponse(session, puzzle, hint, game.CompletedScore);
        }

        var assignment = new BonusPuzzleAssignment { PuzzleId = game.PuzzleId };
        ApplyBonusProgress(assignment, game);
        assignment.IsCompleted = game.IsFinalized;
        return ToBonusSessionResponse(assignment, puzzle, hint);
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

    private async Task<BonusPuzzleResponse> ReadBonusAsync(BonusPuzzleAssignment assignment, CachedPuzzle puzzle)
    {
        if (assignment.IsCompleted || assignment.StartedAtUtc == null)
            return CreateBonusResponse(assignment, puzzle);

        var game = await _sessions.GetAsync(GameSessionType.Bonus, assignment.Id);
        if (game == null || game.UserId != assignment.UserId)
            throw new AppException(409, "SESSION_NOT_FOUND");

        // Overlay Redis progress on a detached response model.
        var view = new BonusPuzzleAssignment { PuzzleId = assignment.PuzzleId };
        ApplyBonusProgress(view, game);
        await _sessions.RememberBonusSessionAsync(game);
        return CreateBonusResponse(view, puzzle);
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

    internal async Task RecoverGameAsync(GameSession game, CancellationToken cancellationToken)
    {
        try
        {
            if (game.Type == GameSessionType.Daily)
                await PersistDailyGameAsync(game, cancellationToken);
            else if (!game.IsSolved || game.Status == GameSessionStatus.PendingFinalization || DateTime.UtcNow >= game.DeadlineUtc)
                await PersistBonusGameAsync(game, cancellationToken);
        }
        catch (AppException exception) when (exception.ErrorCode == "INVALID_ACCESS_TOKEN")
        {
            // The lock query confirms that the account no longer exists.
            var current = await _sessions.GetAsync(game.Type, game.Id);
            if (current != null)
                await MarkFinalizedAsync(await BeginFinalizationAsync(current));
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
                if (game.IsSolved)
                {
                    var puzzle = await GetCachedPuzzleAsync(session.PuzzleId, cancellationToken);
                    (_, outboxCreated) = await FinalizeDailySessionAsync(session, puzzle, session.PuzzleDate, cancellationToken);
                    if (outboxCreated && session.UserId.HasValue && session.WrongMoves == 0 && !session.UsedHint)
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
        session.CompletedAtUtc = game.CompletedAtUtc;
        session.IsCompleted = game.IsSolved;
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
        assignment.CompletedAtUtc = game.CompletedAtUtc;
        assignment.CompensatedOpponentMoves = game.CompensatedOpponentMoves;
        assignment.ServerCompensationMilliseconds = game.ServerCompensationMilliseconds;
        assignment.NextMoveAllowedAtUtc = game.NextMoveAllowedAtUtc;
        assignment.TotalElapsedMilliseconds = game.TotalElapsedMilliseconds;
        assignment.AnimationCompensationMilliseconds = game.AnimationCompensationMilliseconds;
        assignment.AdjustedElapsedMilliseconds = game.AdjustedElapsedMilliseconds;
    }
}
