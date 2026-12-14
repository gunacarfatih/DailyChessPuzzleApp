namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record TypingStatusResponse(
    Guid ConversationId,
    bool IsTyping,
    int ExpiresInSeconds);