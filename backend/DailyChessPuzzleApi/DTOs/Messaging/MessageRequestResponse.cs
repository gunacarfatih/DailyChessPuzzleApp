using DailyChessPuzzleApi.Models.Messaging;

namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record MessageRequestResponse(
    Guid RequestId,
    Guid ConversationId,
    MessageRequestStatus Status,
    DateTime CreatedAtUtc,
    DateTime? RespondedAtUtc);