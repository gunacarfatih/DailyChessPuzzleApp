namespace DailyChessPuzzleApi.Models.Battle;

public sealed class BattleSession
{
    public Guid Id { get; set; }

    public BattleMatchType Type { get; set; }

    public BattleMatchStatus Status { get; set; } =
        BattleMatchStatus.Waiting;

    public int DurationSeconds { get; set; }

    public DateOnly? RatingDay { get; set; }

    public BattlePlayerState PlayerA { get; set; } = new();

    public BattlePlayerState PlayerB { get; set; } = new();

    public List<BattlePuzzleEntry> Puzzles { get; set; } = [];

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? StartedAtUtc { get; set; }

    public DateTime? DeadlineUtc { get; set; }

    public DateTime? CompletedAtUtc { get; set; }

    public int? WinnerUserId { get; set; }

    public BattleCompletionReason? CompletionReason { get; set; }

    public Guid? InvitationId { get; set; }

    public Guid? RematchOfId { get; set; }

    public long Version { get; set; }

    public bool IsFinalized { get; set; }
}