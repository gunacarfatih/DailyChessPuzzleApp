using DailyChessPuzzleApi.Models.Practice;

namespace DailyChessPuzzleApi.Services.Practice;

public sealed class PracticeRules
{
    public PracticeRatingBand GetRatingBand(
        PracticeDifficulty? difficulty)
    {
        return difficulty switch
        {
            null => new(800, 3200),
            PracticeDifficulty.Beginner => new(800, 1199),
            PracticeDifficulty.Easy => new(1200, 1599),
            PracticeDifficulty.Intermediate => new(1600, 1999),
            PracticeDifficulty.Hard => new(2000, 2399),
            PracticeDifficulty.Expert => new(2400, 2799),
            PracticeDifficulty.Master => new(2800, 3200),
            _ => throw new ArgumentOutOfRangeException(
                nameof(difficulty))
        };
    }

    public bool IsPerfect(
        PracticePuzzleOutcome outcome,
        int wrongMoves,
        int hintCount)
    {
        return outcome == PracticePuzzleOutcome.Solved
            && wrongMoves == 0
            && hintCount == 0;
    }

    public bool CanUseHint(PracticeSession session)
    {
        return session.Status == PracticeSessionStatus.Active
            && session.CurrentOutcome is null
            && !session.HintedMoveIndices.Contains(
                session.CurrentMoveIndex);
    }
}