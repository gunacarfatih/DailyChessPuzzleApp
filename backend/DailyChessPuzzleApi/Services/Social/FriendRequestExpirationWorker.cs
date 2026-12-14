using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class FriendRequestExpirationWorker(
    IServiceScopeFactory scopeFactory,
    IOptions<SocialSettings> options,
    ILogger<FriendRequestExpirationWorker> logger)
    : BackgroundService
{
    protected override async Task ExecuteAsync(
        CancellationToken stoppingToken)
    {
        if (!options.Value.Enabled)
            return;

        using var timer = new PeriodicTimer(
            TimeSpan.FromMinutes(5));

        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await using var scope =
                    scopeFactory.CreateAsyncScope();

                var expiration = scope.ServiceProvider
                    .GetRequiredService<
                        FriendRequestExpirationService>();

                var count = await expiration.ExpireAllAsync(
                    DateTime.UtcNow,
                    stoppingToken);

                if (count > 0)
                {
                    logger.LogInformation(
                        "Expired {Count} friend requests.",
                        count);
                }
            }
            catch (OperationCanceledException)
                when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception exception)
            {
                logger.LogError(
                    exception,
                    "Friend request expiration failed.");
            }

            try
            {
                if (!await timer.WaitForNextTickAsync(
                        stoppingToken))
                {
                    break;
                }
            }
            catch (OperationCanceledException)
                when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
        }
    }
}