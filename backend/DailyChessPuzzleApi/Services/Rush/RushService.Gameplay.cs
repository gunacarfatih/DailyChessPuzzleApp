using System.Text.Json;
using System.Text.RegularExpressions;
using DailyChessPuzzleApi.DTOs.Rush;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Rush;

namespace DailyChessPuzzleApi.Services.Rush;

public sealed partial class RushService
{
    public async Task<RushSessionResponse> SubmitMoveAsync(
        Guid sessionId,
        int? userId,
        string? clientId,
        RushMoveRequest request,
        CancellationToken cancellationToken = default)
    {
        if (request.OperationId == Guid.Empty ||
            request.PuzzleId <= 0 ||
            request.Version < 0 ||
            string.IsNullOrWhiteSpace(request.Move) ||
            !Regex.IsMatch(
                request.Move,
                @"\A[a-h][1-8][a-h][1-8][qrbn]?\z"))
        {
            throw new AppException(400, "INVALID_RUSH_MOVE");
        }

        var fingerprint =
            RushOperationFingerprint.Create(request);

        var session = await GetOwnedSessionAsync(
            sessionId, userId, clientId, cancellationToken);

        var previous = await store.GetOperationAsync(
            sessionId, request.OperationId);

        if (previous != null)
            return Replay(previous, fingerprint);

        if (session.Status != RushSessionStatus.Active ||
            session.Version != request.Version ||
            session.CurrentPuzzleId != request.PuzzleId)
        {
            previous = await store.GetOperationAsync(
                sessionId, request.OperationId);

            if (previous != null)
                return Replay(previous, fingerprint);

            if (session.Status != RushSessionStatus.Active)
            {
                throw new AppException(
                    409, "RUSH_SESSION_COMPLETED");
            }

            throw new AppException(
                409, "SESSION_VERSION_CONFLICT");
        }

        var now = DateTime.UtcNow;

        if (rules.HasExpired(session, now))
        {
            await RecoverAsync(sessionId, cancellationToken);

            throw new AppException(409, "RUSH_TIME_EXPIRED");
        }

        var puzzle = await LoadPuzzleAsync(
            session.CurrentPuzzleId,
            cancellationToken);

        if (!moveValidator.IsValidMoveIndex(
            puzzle.Moves, session.CurrentMoveIndex))
        {
            throw new AppException(503, "PUZZLE_MOVES_INVALID");
        }

        bool correct = moveValidator.IsCorrectMove(
            puzzle.Moves,
            session.CurrentMoveIndex,
            request.Move);

        bool solved = false;
        string? opponentMove = null;

        if (correct)
        {
            session.CurrentMoveIndex++;

            if (session.CurrentMoveIndex >= puzzle.Moves.Length)
            {
                solved = true;
                session.Score++;
            }
            else
            {
                opponentMove =
                    puzzle.Moves[session.CurrentMoveIndex];

                session.CurrentMoveIndex++;
            }
        }
        else
        {
            session.WrongMoves++;

            if (rules.HasReachedWrongMoveLimit(session))
            {
                Complete(
                    session,
                    RushSessionStatus.WrongMoveLimitReached,
                    now);
            }
        }

        if (session.Status == RushSessionStatus.Active &&
            (solved || !correct))
        {
            var next = await SelectPuzzleAsync(
                session.Score,
                session.UsedPuzzleIds,
                cancellationToken);

            if (next == null)
            {
                Complete(
                    session,
                    RushSessionStatus.PuzzlePoolExhausted,
                    now);
            }
            else
            {
                session.CurrentPuzzleId = next.Id;
                session.CurrentMoveIndex = 1;
                session.UsedPuzzleIds.Add(next.Id);
                puzzle = next;
            }
        }

        var response = CreateResponse(
            session,
            puzzle,
            correct,
            solved,
            opponentMove,
            session.Version + 1);

        var operation = new RushOperationRecord(
            request.OperationId,
            fingerprint,
            session.Version + 1,
            JsonSerializer.Serialize(response, JsonOptions));

        var result = await store.TryUpdateAsync(
            session,
            session.Version,
            operation);

        if (result.Result == RushUpdateResult.AlreadyProcessed &&
            result.Operation != null)
        {
            return Replay(result.Operation, fingerprint);
        }

        if (result.Result == RushUpdateResult.TimeExpired)
        {
            await RecoverAsync(sessionId, cancellationToken);

            throw new AppException(409, "RUSH_TIME_EXPIRED");
        }

        if (result.Result == RushUpdateResult.OperationConflict)
            throw new AppException(409, "OPERATION_CONFLICT");

        if (result.Result is
            RushUpdateResult.VersionConflict or
            RushUpdateResult.InvalidStatus)
        {
            var committed = await store.GetOperationAsync(
                sessionId, request.OperationId);

            if (committed != null)
                return Replay(committed, fingerprint);

            throw new AppException(
                409, "SESSION_VERSION_CONFLICT");
        }

        if (result.Result != RushUpdateResult.Success)
            throw new AppException(503, "RUSH_SESSION_UNAVAILABLE");

        if (session.Status != RushSessionStatus.Active)
            await finalizer.FinalizeAsync(session, cancellationToken);

        return response;
    }

    private static RushSessionResponse Replay(
        RushOperationRecord record,
        string fingerprint)
    {
        if (!string.Equals(
            record.Fingerprint,
            fingerprint,
            StringComparison.Ordinal))
        {
            throw new AppException(409, "OPERATION_CONFLICT");
        }

        return JsonSerializer.Deserialize<RushSessionResponse>(
            record.ResponseJson,
            JsonOptions)
            ?? throw new InvalidOperationException(
                "Invalid Rush operation response.");
    }
}