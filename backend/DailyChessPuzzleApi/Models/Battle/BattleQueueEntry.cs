namespace DailyChessPuzzleApi.Models.Battle;

public sealed record BattleQueueEntry(
    Guid TicketId,
    int UserId,
    int Rating,
    int DurationSeconds,
    DateTime EnqueuedAtUtc);