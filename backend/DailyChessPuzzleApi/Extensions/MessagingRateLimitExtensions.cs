using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Extensions;

public static class MessagingRateLimitExtensions
{
    public static IServiceCollection AddMessagingRateLimits(
        this IServiceCollection services)
    {
        services.Configure<RateLimiterOptions>(options =>
        {
            AddPolicy(options, "messaging-read", 180, 60);
            AddPolicy(options, "messaging-write", 30, 60);
            AddPolicy(options, "messaging-send", 60, 60);
            AddPolicy(options, "messaging-receipt", 120, 60);
            AddPolicy(options, "messaging-typing", 120, 60);
            AddPolicy(options, "messaging-report", 5, 3600);
        });

        return services;
    }

    private static void AddPolicy(
        RateLimiterOptions options,
        string name,
        int permits,
        int seconds)
    {
        RateLimitingExtensions.AddUserOrIpPolicy(
            options,
            name,
            permits,
            TimeSpan.FromSeconds(seconds));
    }
}
