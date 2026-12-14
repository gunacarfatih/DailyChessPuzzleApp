namespace DailyChessPuzzleApi.Models.Rush;

public enum RushSessionStatus
{
    Active = 1,
    TimeExpired = 2,
    WrongMoveLimitReached = 3,
    PuzzlePoolExhausted = 4,
    Abandoned = 5
}