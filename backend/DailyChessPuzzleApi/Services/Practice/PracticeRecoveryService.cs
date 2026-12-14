namespace DailyChessPuzzleApi.Services.Practice;

public sealed class PracticeRecoveryService(
    IPracticeAttemptRecovery recovery,
    IServiceScopeFactory scopeFactory,
    ILogger<PracticeRecoveryService> logger)
    : BackgroundService
{
    protected override async Task ExecuteAsync(
        CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await foreach (var session in
                    recovery.GetPendingAsync(stoppingToken))
                {
                    try
                    {
                        await using var scope =
                            scopeFactory.CreateAsyncScope();

                        var writer = scope.ServiceProvider
                            .GetRequiredService<PracticeAttemptWriter>();

                        await writer.PersistAsync(
                            session, stoppingToken);

                        await recovery.AcknowledgeAsync(
                            session.Id,
                            session.PendingAttempts
                                .Select(x => x.Id)
                                .ToArray());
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
                            "Practice result recovery failed. Session: {SessionId}",
                            session.Id);
                    }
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
                    "Practice recovery scan failed.");
            }

            await Task.Delay(
                TimeSpan.FromSeconds(15),
                stoppingToken);
        }
    }
}