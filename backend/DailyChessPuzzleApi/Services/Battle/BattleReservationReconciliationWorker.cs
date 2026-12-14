using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleReservationReconciliationWorker(
    IServiceScopeFactory scopes,
    IOptions<BattleSettings> options,
    ILogger<BattleReservationReconciliationWorker> logger)
    : BackgroundService
{
    protected override async Task ExecuteAsync(
        CancellationToken stoppingToken)
    {
        if (!options.Value.Enabled)
            return;

        using var timer = new PeriodicTimer(
            TimeSpan.FromSeconds(30));

        while (await timer.WaitForNextTickAsync(stoppingToken))
        {
            try
            {
                await using var scope =
                    scopes.CreateAsyncScope();

                var service = scope.ServiceProvider
                    .GetRequiredService<
                        BattleReservationReconciliationService>();

                var count = await service.ReconcileAsync(
                    stoppingToken);

                if (count > 0)
                {
                    logger.LogWarning(
                        "Cancelled {Count} orphan Battle reservations.",
                        count);
                }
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
                    "Battle reservation reconciliation failed.");
            }
        }
    }
}