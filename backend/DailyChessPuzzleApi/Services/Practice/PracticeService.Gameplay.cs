using System.Text.Json;
using System.Text.RegularExpressions;
using DailyChessPuzzleApi.DTOs.Practice;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Models.Practice;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Practice;

public sealed partial class PracticeService
{
    public async Task<PracticeSessionResponse> ApplyAsync(
        Guid sessionId,
        int? userId,
        string? clientId,
        PracticeActionRequest request,
        CancellationToken cancellationToken = default)
    {
        ValidateRequest(request);

        var session = await GetOwnedSessionAsync(
            sessionId, userId, clientId, cancellationToken);

        var fingerprint =
            PracticeOperationFingerprint.Create(request);

        var previous = await store.GetOperationAsync(
            sessionId, request.OperationId);

        if (previous is not null)
            return Replay(previous, fingerprint);

        if (session.Status != PracticeSessionStatus.Active ||
            session.Version != request.Version ||
            session.CurrentPuzzleId != request.PuzzleId)
        {
            previous = await store.GetOperationAsync(
                sessionId, request.OperationId);

            if (previous is not null)
                return Replay(previous, fingerprint);

            throw Error(409, "PRACTICE_SESSION_CONFLICT");
        }

        CachedPuzzle? puzzle = await LoadPuzzleAsync(
            session.CurrentPuzzleId, cancellationToken);

        var now = DateTime.UtcNow;

        bool? isCorrect = null;
        string? opponentMove = null;
        string? hintMove = null;
        string[]? solution = null;

        var playable = !session.CurrentOutcome.HasValue;

        switch (request.Action)
        {
            case PracticeActionType.Move:
            {
                EnsurePlayable(playable);

                var result = engine.ApplyMove(
                    session, puzzle, request.Move!);

                isCorrect = result.IsCorrect;
                opponentMove = result.OpponentMove;

                if (result.PuzzleSolved)
                {
                    await CompleteAsync(
                        session,
                        PracticePuzzleOutcome.Solved,
                        puzzle.Rating,
                        now,
                        cancellationToken);
                }

                break;
            }

            case PracticeActionType.Hint:
            {
                EnsurePlayable(playable);

                hintMove = engine.ApplyHint(session, puzzle);
                break;
            }

            case PracticeActionType.Skip:
            {
                EnsurePlayable(playable);

                await CompleteAsync(
                    session,
                    PracticePuzzleOutcome.Skipped,
                    puzzle.Rating,
                    now,
                    cancellationToken);

                break;
            }

            case PracticeActionType.RevealSolution:
            {
                EnsurePlayable(playable);

                solution = engine.RevealSolution(
                    session, puzzle);

                await CompleteAsync(
                    session,
                    PracticePuzzleOutcome.SolutionRevealed,
                    puzzle.Rating,
                    now,
                    cancellationToken);

                break;
            }

            case PracticeActionType.NextPuzzle:
            {
                if (playable)
                    throw Error(409, "PRACTICE_PUZZLE_NOT_COMPLETED");

                var next = await SelectPuzzleAsync(
                    session.Difficulty,
                    session.Themes,
                    session.UsedPuzzleIds,
                    cancellationToken);

                if (next is null)
                {
                    engine.Finish(
                        session,
                        PracticeSessionStatus.PoolExhausted,
                        now);

                    puzzle = null;
                }
                else
                {
                    engine.StartNextPuzzle(
                        session, next.Id, now);

                    puzzle = next;
                }

                break;
            }

            case PracticeActionType.Finish:
            {
                if (playable)
                {
                    await CompleteAsync(
                        session,
                        PracticePuzzleOutcome.Skipped,
                        puzzle.Rating,
                        now,
                        cancellationToken);
                }

                engine.Finish(
                    session,
                    PracticeSessionStatus.Completed,
                    now);

                puzzle = null;
                break;
            }

            default:
                throw Error(400, "PRACTICE_INVALID_ACTION");
        }

        session.LastActivityAtUtc = now;

        var response = CreateResponse(
            session,
            puzzle,
            isCorrect,
            opponentMove,
            hintMove,
            solution,
            request.Version + 1);

        var operation = new PracticeOperationRecord(
            request.OperationId,
            fingerprint,
            request.Version + 1,
            JsonSerializer.Serialize(response, JsonOptions));

        var resultUpdate = await store.TryUpdateAsync(
            session, request.Version, operation);

        if (resultUpdate.Result ==
            PracticeUpdateResult.AlreadyProcessed &&
            resultUpdate.Operation is not null)
        {
            return Replay(
                resultUpdate.Operation, fingerprint);
        }

        if (resultUpdate.Result ==
            PracticeUpdateResult.OperationConflict)
        {
            throw Error(409, "PRACTICE_OPERATION_CONFLICT");
        }

        if (resultUpdate.Result ==
            PracticeUpdateResult.NotFound)
        {
            throw Error(404, "PRACTICE_SESSION_NOT_FOUND");
        }

        if (resultUpdate.Result ==
                PracticeUpdateResult.VersionConflict ||
            resultUpdate.Result ==
                PracticeUpdateResult.InvalidStatus)
        {
            previous = await store.GetOperationAsync(
                sessionId, request.OperationId);

            if (previous is not null)
                return Replay(previous, fingerprint);

            throw Error(409, "PRACTICE_SESSION_CONFLICT");
        }

        if (resultUpdate.Result !=
            PracticeUpdateResult.Success)
        {
            throw Error(503, "PRACTICE_UPDATE_FAILED");
        }

        await TryPersistAsync(
            session, cancellationToken);

        return response;
    }

    private async Task CompleteAsync(
        PracticeSession session,
        PracticePuzzleOutcome outcome,
        int rating,
        DateTime now,
        CancellationToken cancellationToken)
    {
        var themes = await context.Puzzles
            .AsNoTracking()
            .Where(x => x.Id == session.CurrentPuzzleId)
            .Select(x => x.Themes)
            .SingleOrDefaultAsync(cancellationToken);

        engine.CompletePuzzle(
            session,
            outcome,
            rating,
            themes ?? string.Empty,
            now);
    }

    private async Task TryPersistAsync(
        PracticeSession session,
        CancellationToken cancellationToken)
    {
        if (session.PendingAttempts.Count == 0)
            return;

        try
        {
            await writer.PersistAsync(
                session, cancellationToken);

            await recovery.AcknowledgeAsync(
                session.Id,
                session.PendingAttempts
                    .Select(x => x.Id)
                    .ToArray());
        }
        catch (OperationCanceledException)
            when (cancellationToken.IsCancellationRequested)
        {
            // Pending results remain available for recovery.
        }
        catch (Exception exception)
        {
            logger.LogWarning(
                exception,
                "Practice result persistence deferred. Session: {SessionId}",
                session.Id);
        }
    }

    private static PracticeSessionResponse Replay(
        PracticeOperationRecord operation,
        string fingerprint)
    {
        if (!string.Equals(
            operation.Fingerprint,
            fingerprint,
            StringComparison.Ordinal))
        {
            throw Error(409, "PRACTICE_OPERATION_CONFLICT");
        }

        return JsonSerializer
            .Deserialize<PracticeSessionResponse>(
                operation.ResponseJson,
                JsonOptions)
            ?? throw Error(503, "PRACTICE_UPDATE_FAILED");
    }

    private static void EnsurePlayable(bool playable)
    {
        if (!playable)
            throw Error(409, "PRACTICE_PUZZLE_COMPLETED");
    }

    private static void ValidateRequest(
        PracticeActionRequest request)
    {
        if (request.OperationId == Guid.Empty ||
            request.Version < 0 ||
            request.Version >= 9_007_199_254_740_991L ||
            request.PuzzleId <= 0 ||
            !Enum.IsDefined(request.Action))
        {
            throw Error(400, "PRACTICE_INVALID_ACTION");
        }

        if (request.Action == PracticeActionType.Move)
        {
            if (request.Move is null ||
                request.Move.Length > 5 ||
                !Regex.IsMatch(
                    request.Move,
                    @"\A[a-h][1-8][a-h][1-8][qrbn]?\z"))
            {
                throw Error(400, "PRACTICE_INVALID_MOVE");
            }
        }
        else if (request.Move is not null)
        {
            throw Error(400, "PRACTICE_INVALID_ACTION");
        }
    }
}