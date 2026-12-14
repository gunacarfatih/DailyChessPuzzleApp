namespace DailyChessPuzzleApi.Services.Rush;

public sealed class RushRecoveryService(
    IRushSessionStore store,
    IServiceScopeFactory scopeFactory,
    ILogger<RushRecoveryService> logger) : BackgroundService
{
    protected override async Task ExecuteAsync(
        CancellationToken stoppingToken)
    {
        using var timer =
            new PeriodicTimer(TimeSpan.FromSeconds(15));

        do
        {
            try
            {
                await foreach (var session in
                    store.GetRecoverableAsync(stoppingToken))
                {
                    try
                    {
                        await using var scope =
                            scopeFactory.CreateAsyncScope();

                        var service = scope.ServiceProvider
                            .GetRequiredService<IRushService>();

                        await service.RecoverAsync(
                            session.Id, stoppingToken);
                    }
                    catch (Exception ex)
                        when (!stoppingToken.IsCancellationRequested)
                    {
                        logger.LogWarning(
                            ex,
                            "Rush recovery failed for {SessionId}",
                            session.Id);
                    }
                }
            }
            catch (Exception ex)
                when (!stoppingToken.IsCancellationRequested)
            {
                logger.LogWarning(
                    ex, "Rush recovery scan failed.");
            }
        }
        while (await timer.WaitForNextTickAsync(stoppingToken));
    }
}