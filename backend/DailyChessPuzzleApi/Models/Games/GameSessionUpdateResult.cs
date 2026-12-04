namespace DailyChessPuzzleApi.Models.Games;

public enum GameSessionUpdateResult
{
    Success = 1,
    NotFound = 2,
    VersionConflict = 3,
    InvalidStatus = 4,
    AlreadyProcessed = 5,
    OperationConflict = 6,
    OperationLimitExceeded = 7,
    OperationResponseTooLarge = 8
}