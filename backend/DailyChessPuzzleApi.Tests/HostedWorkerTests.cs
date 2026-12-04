using DailyChessPuzzleApi.Services;
using DailyChessPuzzleApi.Services.Interfaces;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging.Abstractions;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class HostedWorkerTests
{
    [Fact]
    public async Task Daily_worker_assigns_the_current_UTC_date_and_stops_during_the_wait()
    {
        var assignment = new DailyProbe();
        using var provider = new ServiceCollection().AddSingleton<IDailyPuzzleService>(assignment).BuildServiceProvider();
        using var worker = new DailyPuzzleBackgroundService(provider.GetRequiredService<IServiceScopeFactory>(),
            NullLogger<DailyPuzzleBackgroundService>.Instance);
        var before = DateOnly.FromDateTime(DateTime.UtcNow);
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(10));
        await worker.StartAsync(timeout.Token);
        var assigned = await assignment.Called.Task.WaitAsync(timeout.Token);
        Assert.InRange(assigned, before, DateOnly.FromDateTime(DateTime.UtcNow));
        await worker.StopAsync(timeout.Token);
        Assert.True(worker.ExecuteTask!.IsCompleted);
    }

    [Fact]
    public async Task Outbox_worker_drains_pending_batches_and_runs_one_cleanup_per_day()
    {
        var probe = new OutboxProbe();
        using var provider = new ServiceCollection().AddSingleton<ILeaderboardOutboxService>(probe).BuildServiceProvider();
        using var worker = new LeaderboardOutboxBackgroundService(provider.GetRequiredService<IServiceScopeFactory>(),
            NullLogger<LeaderboardOutboxBackgroundService>.Instance, new LeaderboardOutboxSignal());
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(10));
        await worker.StartAsync(timeout.Token);
        await probe.SecondBatch.Task.WaitAsync(timeout.Token);
        await worker.StopAsync(timeout.Token);
        Assert.Equal(2, probe.Batches);
        Assert.InRange(probe.Cleanups, 1, probe.FirstDay == DateOnly.FromDateTime(DateTime.UtcNow) ? 1 : 2);
    }

    private sealed class DailyProbe : IDailyPuzzleService
    {
        public TaskCompletionSource<DateOnly> Called { get; } = new(TaskCreationOptions.RunContinuationsAsynchronously);
        public Task AssignDailyPuzzleAsync(DateOnly puzzleDate, CancellationToken cancellationToken = default)
        {
            Called.TrySetResult(puzzleDate);
            return Task.CompletedTask;
        }
    }

    private sealed class OutboxProbe : ILeaderboardOutboxService
    {
        public DateOnly FirstDay { get; } = DateOnly.FromDateTime(DateTime.UtcNow);
        public TaskCompletionSource SecondBatch { get; } = new(TaskCreationOptions.RunContinuationsAsynchronously);
        public int Batches { get; private set; }
        public int Cleanups { get; private set; }
        public Task<bool> ProcessPendingAsync(CancellationToken cancellationToken)
        {
            Batches++;
            if (Batches == 2) SecondBatch.TrySetResult();
            return Task.FromResult(Batches == 1);
        }
        public Task CleanupCompletedAsync(CancellationToken cancellationToken)
        {
            Cleanups++;
            return Task.CompletedTask;
        }
    }
}
