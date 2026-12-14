namespace DailyChessPuzzleApi.Models.Battle;

public sealed class BattleMatch
{
    public Guid Id { get; set; }

    public BattleMatchType Type { get; set; }

    public BattleMatchStatus Status { get; set; }

    public int DurationSeconds { get; set; }

    public DateOnly? RatingDay { get; set; }

    public bool IsRatingApplied { get; set; }

    public int? PlayerAId { get; set; }

    public int? PlayerBId { get; set; }

    public int? WinnerUserId { get; set; }

    public BattleCompletionReason? CompletionReason { get; set; }

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? StartedAtUtc { get; set; }

    public DateTime? CompletedAtUtc { get; set; }

    public Guid? RematchOfId { get; set; }

    public long Version { get; set; }
}