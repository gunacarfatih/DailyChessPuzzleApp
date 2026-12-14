namespace DailyChessPuzzleApi.Models.Battle;

public enum BattleCompletionReason
{
    TimeExpired = 1,
    PlayerForfeit = 2,
    ReconnectTimeout = 3,
    BothDisconnected = 4,
    ServerFailure = 5,
    PuzzlePoolExhausted = 6
}