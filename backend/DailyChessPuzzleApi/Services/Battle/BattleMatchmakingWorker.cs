using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleMatchmakingWorker(
    IServiceScopeFactory scopes,
    IOptions<BattleSettings> options,
    ILogger<BattleMatchmakingWorker> logger)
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
            foreach (var duration in
                options.Value.AllowedDurationSeconds)
            {
                try
                {
                    for (var i = 0; i < 10; i++)
                    {
                        await using var scope =
                            scopes.CreateAsyncScope();

                        var service = scope.ServiceProvider
                            .GetRequiredService<
                                BattleMatchmakingService>();

                        var publisher = scope.ServiceProvider
                            .GetRequiredService<
                                IBattleNotificationPublisher>();

                        var match = await service.TryMatchAsync(
                            duration,
                            stoppingToken);

                        if (match is null)
                            break;

                        await publisher.PublishAsync(
                            match,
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
                        "Battle matchmaking failed.");
                }
            }
        }
    }
}