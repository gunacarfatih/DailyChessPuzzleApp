using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleConnectionWorker(
    IServiceScopeFactory scopes,
    IOptions<BattleSettings> options,
    ILogger<BattleConnectionWorker> logger)
    : BackgroundService
{
    protected override async Task ExecuteAsync(
        CancellationToken stoppingToken)
    {
        if (!options.Value.Enabled)
            return;

        using var timer = new PeriodicTimer(
            TimeSpan.FromSeconds(2));

        while (await timer.WaitForNextTickAsync(
            stoppingToken))
        {
            try
            {
                await using var scope =
                    scopes.CreateAsyncScope();

                var store = scope.ServiceProvider
                    .GetRequiredService<
                        IBattleSessionStore>();

                var coordinator = scope.ServiceProvider
                    .GetRequiredService<
                        BattleConnectionCoordinator>();

                var ids = await store.GetRecoverableAsync(
                    stoppingToken);

                foreach (var id in ids)
                {
                    await coordinator.SynchronizeAsync(
                        id,
                        stoppingToken);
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
                    "Battle connection monitoring failed.");
            }
        }
    }
}