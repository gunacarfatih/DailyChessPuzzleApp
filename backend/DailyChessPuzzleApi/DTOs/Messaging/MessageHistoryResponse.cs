namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record MessageHistoryResponse(
    Guid ConversationId,
    IReadOnlyList<MessageResponse> Messages,
    bool HasMore,
    long? NextBeforeSequence);