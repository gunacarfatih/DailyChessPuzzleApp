namespace DailyChessPuzzleApi.Models.Rush;

public enum RushUpdateResult
{
    Success = 1,
    NotFound = 2,
    VersionConflict = 3,
    InvalidStatus = 4,
    AlreadyProcessed = 5,
    OperationConflict = 6,
    OperationLimitExceeded = 7,
    OperationResponseTooLarge = 8,
    TimeExpired = 9
}