using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.DTOs.Battle;

public sealed record BattleInvitationDto(
    Guid InvitationId,
    string? SenderPublicId,
    string? RecipientPublicId,
    BattleMatchType MatchType,
    BattleInvitationStatus Status,
    int DurationSeconds,
    DateTime CreatedAtUtc,
    DateTime ExpiresAtUtc,
    DateTime? RespondedAtUtc,
    Guid? MatchId,
    Guid? ConversationId,
    Guid? RematchOfId,
    long Version);