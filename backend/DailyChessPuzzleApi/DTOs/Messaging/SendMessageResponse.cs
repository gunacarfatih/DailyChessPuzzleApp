using DailyChessPuzzleApi.Models.Messaging;

namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record SendMessageResponse(
    MessageResponse Message,
    ConversationStatus ConversationStatus,
    Guid? MessageRequestId);