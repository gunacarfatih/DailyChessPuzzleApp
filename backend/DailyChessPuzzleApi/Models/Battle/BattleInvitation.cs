namespace DailyChessPuzzleApi.Models.Battle;

public sealed class BattleInvitation
{
    public Guid Id { get; set; }

    public int? SenderId { get; set; }

    public int? RecipientId { get; set; }

    public Guid? ConversationId { get; set; }

    public Guid? MatchId { get; set; }

    public Guid? RematchOfId { get; set; }

    public int DurationSeconds { get; set; }

    public BattleMatchType MatchType { get; set; } =
        BattleMatchType.Friendly;

    public BattleInvitationStatus Status { get; set; } =
        BattleInvitationStatus.Pending;

    public DateTime CreatedAtUtc { get; set; }

    public DateTime ExpiresAtUtc { get; set; }

    public DateTime? RespondedAtUtc { get; set; }

    public long Version { get; set; }
}