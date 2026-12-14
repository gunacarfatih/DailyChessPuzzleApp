namespace DailyChessPuzzleApi.Models.Battle;

public sealed record BattleStoreResult(
    BattleUpdateResult Result,
    BattleOperationRecord? Operation = null);