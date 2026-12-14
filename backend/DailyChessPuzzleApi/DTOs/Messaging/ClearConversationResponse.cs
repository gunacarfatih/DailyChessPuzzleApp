namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record ClearConversationResponse(
    Guid ConversationId,
    long HiddenThroughSequence,
    DateTime ClearedAtUtc);