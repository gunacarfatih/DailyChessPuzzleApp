namespace DailyChessPuzzleApi.Services.Games;

public sealed class GameSessionRecoveryService(
    IGameSessionStore sessions,
    IServiceScopeFactory scopes,
    ILogger<GameSessionRecoveryService> logger) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(TimeSpan.FromSeconds(15));

        do
        {
            try
            {
                await foreach (var session in sessions.GetUnfinalizedAsync(stoppingToken))
                {
                    try
                    {
                        await using var scope = scopes.CreateAsyncScope();
                        var service = scope.ServiceProvider.GetRequiredService<PuzzleService>();
                        await service.RecoverGameAsync(session, stoppingToken);
                    }
                    catch (Exception exception) when (!stoppingToken.IsCancellationRequested)
                    {
                        logger.LogWarning(exception, "Game session {Type}/{Id} remains eligible for recovery.",
                            session.Type, session.Id);
                    }
                }
            }
            catch (Exception exception) when (!stoppingToken.IsCancellationRequested)
            {
                logger.LogWarning(exception, "Could not scan Redis for unfinished game results.");
            }
        }
        while (await timer.WaitForNextTickAsync(stoppingToken));
    }
}
