using DailyChessPuzzleApi.Models.Messaging;

namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record ConversationResponse(
    Guid ConversationId,
    ConversationStatus Status,
    long LastMessageSequence,
    DateTime CreatedAtUtc,
    DateTime UpdatedAtUtc,
    DateTime? LastMessageAtUtc,
    bool CanSendDirectly,
    bool RequiresMessageRequest);