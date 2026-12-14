using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleInvitationExpirationWorker(
    IServiceScopeFactory scopes,
    IOptions<BattleSettings> options,
    ILogger<BattleInvitationExpirationWorker> logger)
    : BackgroundService
{
    protected override async Task ExecuteAsync(
        CancellationToken stoppingToken)
    {
        if (!options.Value.Enabled)
            return;

        using var timer = new PeriodicTimer(
            TimeSpan.FromSeconds(5));

        while (await timer.WaitForNextTickAsync(
            stoppingToken))
        {
            try
            {
                await using var scope =
                    scopes.CreateAsyncScope();

                var expiration = scope.ServiceProvider
                    .GetRequiredService<
                        BattleInvitationExpirationService>();

                await expiration.ExpireAsync(
                    DateTime.UtcNow,
                    cancellationToken: stoppingToken);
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
            }
        }
    }
}