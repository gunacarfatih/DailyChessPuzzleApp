namespace DailyChessPuzzleApi.Models.Games;

public sealed record GameSessionOperationResult(
    GameSessionUpdateResult Result,
    GameSessionOperationRecord? OperationRecord = null);