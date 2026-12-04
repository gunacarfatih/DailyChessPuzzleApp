namespace DailyChessPuzzleApi.Models.Games;

public enum GameSessionStatus
{
    Active = 1,
    Solved = 2,
    Expired = 3,
    PendingFinalization = 4,
    Finalized = 5
}