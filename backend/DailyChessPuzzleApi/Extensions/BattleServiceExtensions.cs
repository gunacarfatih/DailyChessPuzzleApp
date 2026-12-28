using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Settings;

namespace DailyChessPuzzleApi.Extensions;

public static class BattleServiceExtensions
{
    public static IServiceCollection AddApplicationBattle(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        services.AddOptions<BattleSettings>()
            .Configure(x =>
            {
                if (configuration.GetSection(
                    $"{BattleSettings.SectionName}:AllowedDurationSeconds")
                    .Exists())
                {
                    x.AllowedDurationSeconds = [];
                }
            })
            .Bind(configuration.GetSection(
                BattleSettings.SectionName))
            .Validate(
                x => x.AllowedDurationSeconds is not null &&
                     x.AllowedDurationSeconds.Length == 2 &&
                     x.AllowedDurationSeconds.Contains(180) &&
                     x.AllowedDurationSeconds.Contains(300),
                "Invalid Battle durations.")
            .Validate(
                x => x.InitialPlayerRating > 0 &&
                     x.ReconnectGraceSeconds > 0 &&
                     x.InvitationExpirationSeconds > 0,
                "Invalid Battle settings.")
            .Validate(
                x => x.MinimumPuzzleRating > 0 &&
                     x.MaximumPuzzleRating >=
                         x.MinimumPuzzleRating &&
                     x.PuzzleRatingStep > 0 &&
                     x.PuzzlesPerLevel > 0 &&
                     x.PuzzleScoreDivisor > 0,
                "Invalid Battle puzzle settings.")
            .Validate(
                x => x.WrongMovePenaltyRatio > 0m &&
                     x.WrongMovePenaltyRatio < 1m &&
                     x.SkipPenaltyRatio >= 0m &&
                     x.SkipPenaltyRatio <= 1m &&
                     x.ScoreDecimalPlaces >= 0 &&
                     x.ScoreDecimalPlaces <= 4,
                "Invalid Battle scoring settings.")
            .Validate(
                x => x.EloKFactor > 0 &&
                     x.FriendlyEloKFactor > 0 &&
                     x.FriendlyEloKFactor <= x.EloKFactor &&
                     x.MaximumDailyRankedFriendlyMatches > 0,
                "Invalid Battle rating settings.")
            .Validate(
                x => x.InitialMatchmakingRatingRange > 0 &&
                     x.MaximumMatchmakingRatingRange >=
                         x.InitialMatchmakingRatingRange &&
                     x.MatchmakingRatingRangeStep > 0 &&
                     x.MatchmakingExpansionSeconds > 0,
                "Invalid Battle matchmaking settings.")
            .ValidateOnStart();

        services.AddSingleton<BattleScoringService>();
        services.AddSingleton<BattleOutcomeResolver>();
        services.AddSingleton<BattleEloService>();
        services.AddSingleton<BattleDifficultyService>();
        services.AddSingleton<BattleMatchmakingRules>();

        services.AddSingleton<
            IBattleSessionStore,
            RedisBattleSessionStore>();

        services.AddSingleton<
            IBattleQueueStore,
            RedisBattleQueueStore>();

        services.AddSingleton<
            IBattleHeartbeatStore,
            RedisBattleHeartbeatStore>();

        services.AddSingleton<
            IBattleNotificationPublisher,
            BattleNotificationPublisher>();

        services.AddScoped<
            IBattlePuzzleSelector,
            BattlePuzzleSelector>();

        services.AddScoped<BattleGameEngine>();
        services.AddScoped<BattlePuzzleSequenceService>();
        services.AddScoped<BattleCompletionService>();
        services.AddScoped<BattleConnectionService>();
        services.AddScoped<BattleConnectionCoordinator>();
        services.AddScoped<BattleSessionFactory>();
        services.AddScoped<BattleMatchmakingService>();
        services.AddScoped<BattleResponseFactory>();

        services.AddScoped<
            IBattleService,
            BattleService>();

        services.AddScoped<BattleQueueService>();
        services.AddScoped<BattleProfileUpdater>();
        services.AddScoped<BattleProfileService>();
        services.AddScoped<BattleResultFactory>();
        services.AddScoped<BattleHistoryService>();

        services.AddScoped<
            IBattleResultFinalizer,
            BattleResultFinalizer>();

        services.AddScoped<BattleRatingQuotaService>();
        services.AddScoped<BattleMatchReservationService>();

        services.AddScoped<
            BattleReservationReconciliationService>();

        services.AddScoped<BattleInvitationAccessPolicy>();
        services.AddSingleton<BattleInvitationExpirationSignal>();
        services.AddScoped<BattleInvitationExpirationService>();
        services.AddScoped<BattleInvitationMapper>();
        services.AddScoped<BattleInvitationService>();
        services.AddScoped<BattleInvitationListService>();
        services.AddScoped<BattleInvitationQueryService>();
        services.AddScoped<BattleInvitationNotificationService>();
        services.AddScoped<BattleSystemMessageWriter>();

        services.AddScoped<BattleAvailabilityFilter>();

        services.AddHostedService<BattleMatchmakingWorker>();
        services.AddHostedService<BattleRecoveryWorker>();
        services.AddHostedService<BattleConnectionWorker>();

        services.AddHostedService<
            BattleInvitationExpirationWorker>();

        services.AddHostedService<
            BattleReservationReconciliationWorker>();

        return services;
    }
}
