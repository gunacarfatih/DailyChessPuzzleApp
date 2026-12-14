namespace DailyChessPuzzleApi.Models.Battle;

public enum BattleUpdateResult
{
    Success = 1,
    NotFound = 2,
    VersionConflict = 3,
    InvalidStatus = 4,
    AlreadyProcessed = 5,
    OperationConflict = 6,
    OperationLimitExceeded = 7,
    OperationResponseTooLarge = 8,
    TimeExpired = 9,
    PlayerNotFound = 10,
    PlayerAlreadyInMatch = 11
}