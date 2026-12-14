using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.DTOs.Battle;

public sealed record BattleQueueTicketDto(
    Guid TicketId,
    int Rating,
    int DurationSeconds,
    DateTime EnqueuedAtUtc);

public sealed record BattleQueueResponse(
    BattleQueueStatus Status,
    BattleQueueTicketDto? Entry)
{
    public static BattleQueueResponse From(
        BattleQueueResult result)
    {
        return new BattleQueueResponse(
            result.Status,
            FromEntry(result.Entry));
    }

    public static BattleQueueTicketDto? FromEntry(
        BattleQueueEntry? entry)
    {
        if (entry is null)
            return null;

        return new BattleQueueTicketDto(
            entry.TicketId,
            entry.Rating,
            entry.DurationSeconds,
            entry.EnqueuedAtUtc);
    }
}