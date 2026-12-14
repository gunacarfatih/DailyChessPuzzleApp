using DailyChessPuzzleApi.Models.Messaging;

namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record MessagingEventDto(
    MessagingEventType Type,
    Guid ConversationId,
    DateTime TimestampUtc);