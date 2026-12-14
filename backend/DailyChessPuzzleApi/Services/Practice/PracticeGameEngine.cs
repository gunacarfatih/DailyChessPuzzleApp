using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Models.Practice;
using DailyChessPuzzleApi.Services.Games;

namespace DailyChessPuzzleApi.Services.Practice;

public sealed class PracticeGameEngine(
    PuzzleMoveValidator validator,
    PracticeRules rules)
{
    public PracticeMoveResult ApplyMove(
        PracticeSession session,
        CachedPuzzle puzzle,
        string move)
    {
        EnsurePlayable(session, puzzle);

        if (!validator.IsValidMoveIndex(
            puzzle.Moves,
            session.CurrentMoveIndex))
        {
            throw new InvalidOperationException(
                "Invalid Practice move index.");
        }

        if (!validator.IsCorrectMove(
            puzzle.Moves,
            session.CurrentMoveIndex,
            move))
        {
            session.CurrentWrongMoves++;
            session.TotalWrongMoves++;

            return new(false, false, null);
        }

        session.CurrentCorrectMoves++;
        session.TotalCorrectMoves++;
        session.CurrentMoveIndex++;

        if (session.CurrentMoveIndex >= puzzle.Moves.Length)
        {
            return new(true, true, null);
        }

        var opponentMove =
            puzzle.Moves[session.CurrentMoveIndex];

        session.CurrentMoveIndex++;

        return new(true, false, opponentMove);
    }

    public string ApplyHint(
        PracticeSession session,
        CachedPuzzle puzzle)
    {
        EnsurePlayable(session, puzzle);

        if (!validator.IsValidMoveIndex(
            puzzle.Moves,
            session.CurrentMoveIndex))
        {
            throw new InvalidOperationException(
                "Invalid Practice hint index.");
        }

        if (rules.CanUseHint(session))
        {
            session.HintedMoveIndices.Add(
                session.CurrentMoveIndex);

            session.CurrentHintCount++;
            session.TotalHints++;
        }

        return puzzle.Moves[session.CurrentMoveIndex];
    }

    public string[] RevealSolution(
        PracticeSession session,
        CachedPuzzle puzzle)
    {
        EnsurePlayable(session, puzzle);

        return puzzle.Moves
            .Skip(session.CurrentMoveIndex)
            .ToArray();
    }

    public void CompletePuzzle(
        PracticeSession session,
        PracticePuzzleOutcome outcome,
        int rating,
        string themes,
        DateTime nowUtc)
    {
        if (session.Status != PracticeSessionStatus.Active ||
            session.CurrentOutcome.HasValue)
        {
            throw new InvalidOperationException(
                "Practice puzzle is already completed.");
        }

        if (!Enum.IsDefined(outcome))
            throw new ArgumentOutOfRangeException(
                nameof(outcome));

        session.CurrentOutcome = outcome;

        switch (outcome)
        {
            case PracticePuzzleOutcome.Solved:
                session.SolvedCount++;

                if (rules.IsPerfect(
                    outcome,
                    session.CurrentWrongMoves,
                    session.CurrentHintCount))
                {
                    session.PerfectCount++;
                }
                break;

            case PracticePuzzleOutcome.Skipped:
                session.SkippedCount++;
                break;

            case PracticePuzzleOutcome.SolutionRevealed:
                session.RevealedCount++;
                break;
        }

        if (session.UserId.HasValue)
        {
            session.PendingAttempts.Add(new PracticeAttempt
            {
                Id = Guid.NewGuid(),
                SessionId = session.Id,
                UserId = session.UserId.Value,
                PuzzleId = session.CurrentPuzzleId,
                Rating = rating,
                Themes = themes,
                Outcome = outcome,
                WrongMoves = session.CurrentWrongMoves,
                CorrectMoves = session.CurrentCorrectMoves,
                HintCount = session.CurrentHintCount,
                StartedAtUtc = session.PuzzleStartedAtUtc,
                CompletedAtUtc = nowUtc,
                DurationMilliseconds = Math.Max(
                    0L,
                    (long)(nowUtc -
                        session.PuzzleStartedAtUtc)
                        .TotalMilliseconds)
            });
        }
    }

    public void StartNextPuzzle(
        PracticeSession session,
        int puzzleId,
        DateTime nowUtc)
    {
        if (session.Status != PracticeSessionStatus.Active ||
            !session.CurrentOutcome.HasValue ||
            puzzleId <= 0 ||
            session.UsedPuzzleIds.Contains(puzzleId))
        {
            throw new InvalidOperationException(
                "Invalid next Practice puzzle.");
        }

        session.CurrentPuzzleId = puzzleId;
        session.CurrentMoveIndex = 1;
        session.CurrentWrongMoves = 0;
        session.CurrentCorrectMoves = 0;
        session.CurrentHintCount = 0;
        session.CurrentOutcome = null;
        session.HintedMoveIndices.Clear();
        session.UsedPuzzleIds.Add(puzzleId);
        session.PuzzleStartedAtUtc = nowUtc;
        session.LastActivityAtUtc = nowUtc;
    }

    public void Finish(
        PracticeSession session,
        PracticeSessionStatus status,
        DateTime nowUtc)
    {
        if (session.Status != PracticeSessionStatus.Active ||
            status == PracticeSessionStatus.Active ||
            !Enum.IsDefined(status))
        {
            throw new InvalidOperationException(
                "Invalid Practice session transition.");
        }

        session.Status = status;
        session.CompletedAtUtc = nowUtc;
        session.LastActivityAtUtc = nowUtc;
    }

    private static void EnsurePlayable(
        PracticeSession session,
        CachedPuzzle puzzle)
    {
        if (session.Status != PracticeSessionStatus.Active ||
            session.CurrentOutcome.HasValue ||
            session.CurrentPuzzleId != puzzle.Id ||
            !puzzle.IsActive)
        {
            throw new InvalidOperationException(
                "Practice puzzle is not playable.");
        }
    }
}

public sealed record PracticeMoveResult(
    bool IsCorrect,
    bool PuzzleSolved,
    string? OpponentMove);