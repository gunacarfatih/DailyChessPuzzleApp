namespace DailyChessPuzzleApi.Models.Battle;

public sealed record BattleQueueResult(
    BattleQueueStatus Status,
    BattleQueueEntry? Entry = null);