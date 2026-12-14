using System.Security.Claims;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Extensions;

public static class BattleRateLimitExtensions
{
    public static IServiceCollection AddBattleRateLimits(
        this IServiceCollection services)
    {
        services.Configure<RateLimiterOptions>(options =>
        {
            AddPolicy(options, "battle-read", 180);
            AddPolicy(options, "battle-write", 30);
            AddPolicy(options, "battle-action", 240);
            AddPolicy(options, "battle-queue", 20);
            AddPolicy(options, "battle-invitation", 15);
            AddPolicy(options, "battle-connect", 30);
        });

        return services;
    }

    private static void AddPolicy(
        RateLimiterOptions options,
        string name,
        int permitLimit)
    {
        options.AddPolicy(name, context =>
        {
            var userId = context.User.FindFirstValue(
                ClaimTypes.NameIdentifier)
                ?? context.User.FindFirstValue("sub");

            var key =
                context.User.Identity?.IsAuthenticated == true &&
                !string.IsNullOrWhiteSpace(userId)
                    ? $"user:{userId}"
                    : $"ip:{context.Connection.RemoteIpAddress}";

            return RateLimitPartition
                .GetFixedWindowLimiter(
                    key,
                    _ => new FixedWindowRateLimiterOptions
                    {
                        PermitLimit = permitLimit,
                        Window = TimeSpan.FromMinutes(1),
                        QueueLimit = 0,
                        AutoReplenishment = true
                    });
        });
    }
}