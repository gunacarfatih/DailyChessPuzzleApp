namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record ConversationMuteResponse(
    Guid ConversationId,
    bool IsMuted,
    DateTime? MutedUntilUtc);