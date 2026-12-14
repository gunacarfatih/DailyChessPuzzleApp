namespace DailyChessPuzzleApi.Models.Practice;

public sealed record PracticeStoreResult(
    PracticeUpdateResult Result,
    PracticeOperationRecord? Operation = null);