using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleInvitationExpirationWorker(
    IServiceScopeFactory scopes,
    IOptions<BattleSettings> options,
    ILogger<BattleInvitationExpirationWorker> logger,
    BattleInvitationExpirationSignal? signal = null)
    : BackgroundService
{
    private static readonly TimeSpan IdlePollingInterval =
        TimeSpan.FromSeconds(30);

    private static readonly TimeSpan ActivePollingInterval =
        TimeSpan.FromSeconds(5);

    private static readonly TimeSpan ErrorDelay =
        TimeSpan.FromSeconds(5);

    private readonly BattleInvitationExpirationSignal _signal =
        signal ?? new BattleInvitationExpirationSignal();

    internal static TimeSpan CalculateDelay(
        DateTime nowUtc,
        DateTime? nextExpirationUtc)
    {
        if (!nextExpirationUtc.HasValue)
            return IdlePollingInterval;

        var remaining =
            nextExpirationUtc.Value - nowUtc;

        if (remaining <= TimeSpan.Zero)
            return TimeSpan.Zero;

        return remaining < ActivePollingInterval
            ? remaining
            : ActivePollingInterval;
    }

    protected override async Task ExecuteAsync(
        CancellationToken stoppingToken)
    {
        if (!options.Value.Enabled)
            return;

        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                TimeSpan delay;

                await using (var scope =
                    scopes.CreateAsyncScope())
                {
                    var expiration = scope.ServiceProvider
                        .GetRequiredService<
                            BattleInvitationExpirationService>();

                    var nextExpiration =
                        await expiration.GetNextExpirationAsync(
                            stoppingToken);

                    delay = CalculateDelay(
                        DateTime.UtcNow,
                        nextExpiration);

                    if (delay == TimeSpan.Zero)
                    {
                        await expiration.ExpireAsync(
                            DateTime.UtcNow,
                            cancellationToken: stoppingToken);

                        continue;
                    }
                }

                // No scoped database resources are retained
                // while waiting for a signal.
                await _signal.WaitAsync(
                    delay,
                    stoppingToken);
            }
            catch (OperationCanceledException)
                when (stoppingToken.IsCancellationRequested)
            {
                return;
            }
            catch (Exception exception)
            {
                logger.LogError(
                    exception,
                    "Battle invitation expiration failed.");

                await Task.Delay(
                    ErrorDelay,
                    stoppingToken);
            }
        }
    }
}
