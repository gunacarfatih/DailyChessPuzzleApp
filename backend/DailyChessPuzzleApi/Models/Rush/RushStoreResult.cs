namespace DailyChessPuzzleApi.Models.Rush;

public sealed record RushStoreResult(
    RushUpdateResult Result,
    RushOperationRecord? Operation = null);