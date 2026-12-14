namespace DailyChessPuzzleApi.Models.Battle;

public sealed class BattlePlayerResult
{
    public Guid Id { get; set; }

    public Guid MatchId { get; set; }

    public int? UserId { get; set; }

    public int PlayerSlot { get; set; }

    public BattleOutcome Outcome { get; set; }

    public decimal Score { get; set; }

    public int SolvedCount { get; set; }

    public int SkippedCount { get; set; }

    public int WrongMoves { get; set; }

    public int CorrectMoves { get; set; }

    public int RatingBefore { get; set; }

    public int RatingAfter { get; set; }

    public int RatingChange { get; set; }

    public bool IsForfeit { get; set; }

    public DateTime CreatedAtUtc { get; set; }
}