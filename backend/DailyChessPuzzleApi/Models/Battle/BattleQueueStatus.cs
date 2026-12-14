namespace DailyChessPuzzleApi.Models.Battle;

public enum BattleQueueStatus
{
    Queued = 1,
    AlreadyQueued = 2,
    AlreadyInMatch = 3,
    Cancelled = 4,
    NotFound = 5,
    Matched = 6,
    Conflict = 7
}