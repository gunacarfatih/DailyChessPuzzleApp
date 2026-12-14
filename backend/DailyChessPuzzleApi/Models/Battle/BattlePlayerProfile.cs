namespace DailyChessPuzzleApi.Models.Battle;

public sealed class BattlePlayerProfile
{
    public int UserId { get; set; }

    public int Rating { get; set; } = 1200;

    public int PeakRating { get; set; } = 1200;

    public int RankedWins { get; set; }

    public int RankedLosses { get; set; }

    public int RankedDraws { get; set; }

    public int RankedFriendlyWins { get; set; }

    public int RankedFriendlyLosses { get; set; }

    public int RankedFriendlyDraws { get; set; }

    public int FriendlyWins { get; set; }

    public int FriendlyLosses { get; set; }

    public int FriendlyDraws { get; set; }

    public int CurrentWinStreak { get; set; }

    public int BestWinStreak { get; set; }

    public long TotalSolvedPuzzles { get; set; }

    public long TotalSkippedPuzzles { get; set; }

    public long TotalWrongMoves { get; set; }

    public long TotalCorrectMoves { get; set; }

    public DateTime CreatedAtUtc { get; set; }

    public DateTime UpdatedAtUtc { get; set; }

    public long Version { get; set; }
}