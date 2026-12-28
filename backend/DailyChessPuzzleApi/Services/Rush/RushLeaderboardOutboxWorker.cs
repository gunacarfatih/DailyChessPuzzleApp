using DailyChessPuzzleApi.Data;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Rush;

public sealed class RushLeaderboardOutboxWorker(
    IServiceScopeFactory scopeFactory,
    RushLeaderboardCache cache,
    RushLeaderboardPublisher publisher,
    ILogger<RushLeaderboardOutboxWorker> logger,
    RushLeaderboardOutboxSignal? signal = null)
    : BackgroundService
{
    private static readonly TimeSpan PollingInterval =
        TimeSpan.FromSeconds(10);

    private readonly RushLeaderboardOutboxSignal _signal =
        signal ?? new RushLeaderboardOutboxSignal();

    private DateTime _nextCleanupUtc = DateTime.MinValue;

    private async Task CleanupAsync(
        CancellationToken cancellationToken)
    {
        var now = DateTime.UtcNow;

        if (now < _nextCleanupUtc)
            return;

        using var scope = scopeFactory.CreateScope();

        var context = scope.ServiceProvider
            .GetRequiredService<ApplicationDbContext>();

        var cutoff = now.AddDays(-7);

        await context.Database.ExecuteSqlInterpolatedAsync(
            $"""
            DELETE FROM "RushLeaderboardOutboxes"
            WHERE "Id" IN (
                SELECT "Id"
                FROM "RushLeaderboardOutboxes"
                WHERE "ProcessedAtUtc" IS NOT NULL
                  AND "ProcessedAtUtc" < {cutoff}
                ORDER BY "Id"
                LIMIT 1000
                FOR UPDATE SKIP LOCKED
            )
            """,
            cancellationToken);

        _nextCleanupUtc = now.AddMinutes(10);
    }

    protected override async Task ExecuteAsync(
        CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                var processed = await ProcessOneAsync(
                    stoppingToken);

                await CleanupAsync(stoppingToken);

                if (!processed)
                {
                    await _signal.WaitAsync(
                        PollingInterval,
                        stoppingToken);
                }
            }
            catch (OperationCanceledException)
                when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception ex)
            {
                logger.LogError(ex,
                    "Rush leaderboard outbox processing failed.");

                await Task.Delay(
                    TimeSpan.FromSeconds(5),
                    stoppingToken);
            }
        }
    }

    private async Task<bool> ProcessOneAsync(
        CancellationToken cancellationToken)
    {
        using var scope = scopeFactory.CreateScope();

        var context = scope.ServiceProvider
            .GetRequiredService<ApplicationDbContext>();

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        var rows = await context.RushLeaderboardOutboxes
            .FromSqlRaw(
                """
                SELECT *
                FROM "RushLeaderboardOutboxes"
                WHERE "ProcessedAtUtc" IS NULL
                  AND (
                    "NextAttemptAtUtc" IS NULL
                    OR "NextAttemptAtUtc" <= CURRENT_TIMESTAMP
                  )
                ORDER BY "Id"
                LIMIT 1
                FOR UPDATE SKIP LOCKED
                """)
            .AsTracking()
            .ToListAsync(cancellationToken);

        var item = rows.SingleOrDefault();

        if (item is null)
        {
            await transaction.CommitAsync(
                cancellationToken);

            return false;
        }

        try
        {
            await cache.InvalidateAsync(
                item.DurationSeconds);

            await publisher.PublishChangeAsync(
                item.DurationSeconds,
                item.CountryCode,
                item.PlayedOn,
                cancellationToken);

            item.ProcessedAtUtc = DateTime.UtcNow;
            item.NextAttemptAtUtc = null;
        }
        catch (OperationCanceledException)
            when (cancellationToken.IsCancellationRequested)
        {
            throw;
        }
        catch (Exception ex)
        {
            item.RetryCount++;

            var seconds = Math.Min(
                300,
                Math.Pow(
                    2,
                    Math.Min(item.RetryCount, 9)));

            item.NextAttemptAtUtc =
                DateTime.UtcNow.AddSeconds(seconds);

            logger.LogWarning(
                ex,
                "Rush outbox retry. Id: {Id}, Retry: {Retry}",
                item.Id,
                item.RetryCount);
        }

        await context.SaveChangesAsync(
            cancellationToken);

        await transaction.CommitAsync(
            cancellationToken);

        return true;
    }
}
