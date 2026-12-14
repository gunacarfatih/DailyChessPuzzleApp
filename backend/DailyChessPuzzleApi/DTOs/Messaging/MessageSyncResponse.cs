namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record MessageSyncResponse(
    Guid ConversationId,
    IReadOnlyList<MessageResponse> Messages,
    long NextAfterSequence,
    long LastMessageSequence,
    bool HasMore);