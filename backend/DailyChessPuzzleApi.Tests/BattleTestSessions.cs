using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Tests;

internal static class BattleTestSessions
{
    internal static readonly DateTime Start =
        new(2026, 12, 14, 9, 0, 0, DateTimeKind.Utc);

    internal static BattleSession Create(int duration = 180)
    {
        return new BattleSession
        {
            Id = Guid.NewGuid(),
            Type = BattleMatchType.Ranked,
            Status = BattleMatchStatus.Active,
            DurationSeconds = duration,
            CreatedAtUtc = Start,
            StartedAtUtc = Start,
            DeadlineUtc = Start.AddSeconds(duration),
            PlayerA = new BattlePlayerState
            {
                UserId = 1,
                RatingAtStart = 1200,
                IsConnected = true,
                IsReady = true
            },
            PlayerB = new BattlePlayerState
            {
                UserId = 2,
                RatingAtStart = 1200,
                IsConnected = true,
                IsReady = true
            },
            Puzzles =
            [
                new BattlePuzzleEntry(0, 101, 800),
                new BattlePuzzleEntry(1, 102, 800)
            ]
        };
    }
}