using DailyChessPuzzleApi.Services.Social;
using DailyChessPuzzleApi.Settings;

namespace DailyChessPuzzleApi.Extensions;

public static class SocialServiceExtensions
{
    public static IServiceCollection AddApplicationSocial(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        services.AddOptions<SocialSettings>()
            .Bind(configuration.GetSection(
                SocialSettings.SectionName))
            .Validate(
                x => x.MaximumFriends is > 0 and <= 500,
                "Invalid maximum friends.")
            .Validate(
                x => x.MaximumOutgoingPendingRequests
                    is > 0 and <= 50,
                "Invalid pending request limit.")
            .Validate(
                x => x.FriendRequestExpirationDays > 0,
                "Invalid request expiration.")
            .Validate(
                x => x.RejectedRequestCooldownDays > 0,
                "Invalid request cooldown.")
            .Validate(
                x => x.MaximumSearchPageSize is > 0 and <= 50,
                "Invalid search page size.")
            .Validate(
                x => x.MaximumReportDescriptionLength
                    is > 0 and <= 1000,
                "Invalid report description length.")
            .Validate(
                x => x.ReportCooldownHours > 0,
                "Invalid report cooldown.")
            .Validate(
                x => x.PresenceHeartbeatSeconds >= 10 &&
                     x.PresenceTtlSeconds >=
                         x.PresenceHeartbeatSeconds * 2L,
                "Invalid presence timing.")
            .ValidateOnStart();

        services.AddScoped<SocialTransactionLocks>();
        services.AddScoped<SocialRelationshipQueries>();
        services.AddScoped<FriendRequestExpirationService>();

        services.AddScoped<
            IFriendRequestService,
            FriendRequestService>();

        services.AddScoped<
            IFriendshipService,
            FriendshipService>();

        services.AddScoped<SocialAccessPolicy>();
        services.AddScoped<SocialUserMapper>();
        services.AddScoped<SocialUserDirectory>();
        services.AddScoped<SocialListService>();
        services.AddScoped<SocialPrivacyService>();
        services.AddScoped<SocialTargetResolver>();
        services.AddScoped<UserReportService>();

        services.AddSingleton<
            ISocialPresenceStore,
            RedisSocialPresenceStore>();

        services.AddScoped<SocialPresenceService>();

        services.AddSingleton<
            ISocialNotificationPublisher,
            SocialNotificationPublisher>();

        services.AddScoped<SocialCommandService>();
        services.AddScoped<SocialRequestCommandService>();

        services.AddScoped<FriendLeaderboardUsers>();
        services.AddScoped<FriendLeaderboardRanking>();
        services.AddScoped<FriendDailyLeaderboardService>();
        services.AddScoped<FriendRushLeaderboardService>();
        services.AddScoped<FriendLeaderboardService>();

        services.AddScoped<SocialAvailabilityFilter>();

        services.AddHostedService<
            FriendRequestExpirationWorker>();

        return services;
    }
}