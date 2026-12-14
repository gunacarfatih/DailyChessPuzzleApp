using DailyChessPuzzleApi.Models.Messaging;

namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record MessageResponse(
    Guid MessageId,
    Guid ConversationId,
    Guid ClientMessageId,
    long Sequence,
    MessageType Type,
    string? Content,
    string? SystemPayloadJson,
    bool IsMine,
    bool IsSenderDeleted,
    DateTime CreatedAtUtc,
    DateTime? EditedAtUtc,
    DateTime? DeletedForEveryoneAtUtc,
    long Version);