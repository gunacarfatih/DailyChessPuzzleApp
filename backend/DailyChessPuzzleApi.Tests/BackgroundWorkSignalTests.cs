using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Services.Rush;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BackgroundWorkSignalTests
{
    [Theory]
    [InlineData("rush")]
    [InlineData("battle")]
    public async Task Notifications_are_coalesced(string type)
    {
        var signal = CreateSignal(type);

        signal.Notify();
        signal.Notify();
        signal.Notify();

        Assert.True(await signal.Wait(
            TimeSpan.Zero,
            CancellationToken.None));

        Assert.False(await signal.Wait(
            TimeSpan.Zero,
            CancellationToken.None));
    }

    [Theory]
    [InlineData("rush")]
    [InlineData("battle")]
    public async Task Notification_wakes_waiting_worker(string type)
    {
        var signal = CreateSignal(type);

        var pending = signal.Wait(
            TimeSpan.FromSeconds(10),
            CancellationToken.None);

        Assert.False(pending.IsCompleted);

        signal.Notify();

        Assert.True(
            await pending.WaitAsync(
                TimeSpan.FromSeconds(5)));
    }

    [Theory]
    [InlineData("rush")]
    [InlineData("battle")]
    public async Task Waiting_worker_supports_cancellation(string type)
    {
        var signal = CreateSignal(type);

        using var cancellation =
            new CancellationTokenSource();

        var pending = signal.Wait(
            TimeSpan.FromSeconds(10),
            cancellation.Token);

        cancellation.Cancel();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => pending);
    }

    [Theory]
    [InlineData("rush")]
    [InlineData("battle")]
    public async Task Signal_is_preserved_before_wait(string type)
    {
        var signal = CreateSignal(type);

        signal.Notify();

        Assert.True(await signal.Wait(
            TimeSpan.Zero,
            CancellationToken.None));
    }

    [Theory]
    [InlineData(null, 30000)]
    [InlineData(-1000, 0)]
    [InlineData(0, 0)]
    [InlineData(250, 250)]
    [InlineData(10000, 5000)]
    public void Battle_expiration_uses_correct_delay(
        int? expirationOffsetMs,
        int expectedDelayMs)
    {
        var now = new DateTime(
            2030, 1, 15,
            12, 0, 0,
            DateTimeKind.Utc);

        DateTime? expiration =
            expirationOffsetMs.HasValue
                ? now.AddMilliseconds(
                    expirationOffsetMs.Value)
                : null;

        var result =
            BattleInvitationExpirationWorker.CalculateDelay(
                now,
                expiration);

        Assert.Equal(
            TimeSpan.FromMilliseconds(expectedDelayMs),
            result);
    }

    private static (
        Action Notify,
        Func<TimeSpan, CancellationToken, Task<bool>> Wait)
        CreateSignal(string type)
    {
        if (type == "rush")
        {
            var signal =
                new RushLeaderboardOutboxSignal();

            return (
                signal.Notify,
                signal.WaitAsync);
        }

        var battleSignal =
            new BattleInvitationExpirationSignal();

        return (
            battleSignal.Notify,
            battleSignal.WaitAsync);
    }
}
