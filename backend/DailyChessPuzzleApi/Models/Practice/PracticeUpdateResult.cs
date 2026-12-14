namespace DailyChessPuzzleApi.Models.Practice;

public enum PracticeUpdateResult
{
    Success = 1,
    NotFound = 2,
    VersionConflict = 3,
    InvalidStatus = 4,
    AlreadyProcessed = 5,
    OperationConflict = 6,
    OperationResponseTooLarge = 7
}