namespace DailyChessPuzzleApi.Extensions;

public static class ApplicationStartupExtensions
{
    public static WebApplicationBuilder AddApplicationDependencies(
        this WebApplicationBuilder builder)
    {
        builder.Services
            .AddApplicationSettings(builder.Configuration)
            .AddApplicationAuthentication(builder.Configuration, out var jwtSettings)
            .AddApplicationRateLimiting()
            .AddApplicationAuthServices(builder.Configuration, jwtSettings)
            .AddApplicationCache(builder.Configuration, out var redisConnectionString)
            .AddApplicationGameSessions(builder.Configuration)
            .AddApplicationSignalR(redisConnectionString)
            .AddApplicationDatabase(builder.Configuration)
            .AddApplicationControllers()
            .AddApplicationHealthChecks()
            .AddApplicationValidation()
            .AddApplicationServices()
            .AddApplicationSocial(builder.Configuration)
            .AddApplicationMessaging(builder.Configuration)
            .AddApplicationBattle(builder.Configuration)
            .AddBattleRateLimits()
            .AddBattleAuthentication()
            .AddMessagingRateLimits()
            .AddSocialRateLimits()
            .AddSocialAuthentication()
            .AddApplicationScoring(builder.Configuration)
            .AddApplicationBackgroundServices()
            .AddApplicationSwagger();

        return builder;
    }
}
