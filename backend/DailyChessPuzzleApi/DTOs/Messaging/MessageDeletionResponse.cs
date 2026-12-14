namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record MessageDeletionResponse(
    Guid MessageId,
    bool Deleted,
    bool DeletedForEveryone,
    DateTime DeletedAtUtc);