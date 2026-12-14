using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.DTOs.Battle;

public sealed record BattleInvitationMessagePayload(
    Guid InvitationId,
    string SenderPublicId,
    string RecipientPublicId,
    BattleMatchType MatchType,
    int DurationSeconds,
    DateTime ExpiresAtUtc);