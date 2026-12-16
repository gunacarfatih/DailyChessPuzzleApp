using System.Security.Claims;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Extensions;

public static class SocialRateLimitExtensions
{
    public static IServiceCollection AddSocialRateLimits(
        this IServiceCollection services)
    {
        services.Configure<RateLimiterOptions>(options =>
        {
            AddPolicy(options, "social-read", 120, 60);
            AddPolicy(options, "social-presence-batch", 20, 60);
            AddPolicy(options, "social-search", 30, 60);
            AddPolicy(options, "social-write", 30, 60);
            AddPolicy(options, "social-request", 10, 60);
            AddPolicy(options, "social-report", 5, 3600);
            AddPolicy(options, "social-connect", 20, 60);
        });

        return services;
    }

    private static void AddPolicy(
        RateLimiterOptions options,
        string name,
        int permitLimit,
        int windowSeconds)
    {
        options.AddPolicy(name, context =>
        {
            var claim = context.User.FindFirstValue(
                ClaimTypes.NameIdentifier)
                ?? context.User.FindFirstValue("sub");

            var key =
                context.User.Identity?.IsAuthenticated == true &&
                int.TryParse(claim, out var userId) &&
                userId > 0
                    ? $"user:{userId}"
                    : $"ip:{context.Connection.RemoteIpAddress?.ToString() ?? "unknown"}";

            return RateLimitPartition.GetFixedWindowLimiter(
                key,
                _ => new FixedWindowRateLimiterOptions
                {
                    PermitLimit = permitLimit,
                    Window = TimeSpan.FromSeconds(windowSeconds),
                    QueueLimit = 0,
                    AutoReplenishment = true
                });
        });
    }
}