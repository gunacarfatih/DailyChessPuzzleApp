using DailyChessPuzzleApi.Services;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class OutboxSignalTests
{
    [Fact]
    public async Task Burst_of_notifications_wakes_one_waiter_and_cancellation_does_not_consume_the_next_signal()
    {
        var signal = new LeaderboardOutboxSignal();
        signal.Notify();
        signal.Notify();
        await signal.WaitAsync(TimeSpan.Zero, default);
        using var cancellation = new CancellationTokenSource();
        var next = signal.WaitAsync(Timeout.InfiniteTimeSpan, cancellation.Token);
        Assert.False(next.IsCompleted);
        cancellation.Cancel();
        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => next);
        var waiter = signal.WaitAsync(Timeout.InfiniteTimeSpan, default);
        signal.Notify();
        await waiter.WaitAsync(TimeSpan.FromSeconds(2));
    }
}
