using DailyChessPuzzleApi.Services.Messaging;
using DailyChessPuzzleApi.Settings;

namespace DailyChessPuzzleApi.Extensions;

public static class MessagingServiceExtensions
{
    public static IServiceCollection AddApplicationMessaging(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        services.AddOptions<MessagingSettings>()
            .Bind(configuration.GetSection(
                MessagingSettings.SectionName))
            .Validate(x =>
                x.MaximumMessageLength > 0 &&
                x.MaximumMessageLength <= 1000 &&
                x.EditWindowMinutes > 0 &&
                x.DeleteForEveryoneWindowMinutes > 0 &&
                x.MaximumMessagesPerMinute > 0 &&
                x.MaximumHistoryPageSize is > 0 and <= 50 &&
                x.MaximumPendingMessagesPerRequest == 1 &&
                x.TypingIndicatorTtlSeconds is > 0 and <= 30 &&
                x.MaximumReportDescriptionLength is > 0 and <= 1000 &&
                x.RejectedRequestCooldownDays > 0,
                "Invalid messaging settings.")
            .ValidateOnStart();

        services.AddScoped<MessagingAccessPolicy>();
        services.AddScoped<ConversationQueries>();
        services.AddScoped<MessageQueries>();
        services.AddScoped<MessageRequestQueries>();
        services.AddScoped<MessageRequestWriter>();
        services.AddScoped<MessageContentValidator>();

        services.AddScoped<
            IConversationService, ConversationService>();

        services.AddScoped<
            IMessageRequestService, MessageRequestService>();

        services.AddScoped<
            IMessageService, MessageService>();

        services.AddScoped<
            IMessageMutationService, MessageMutationService>();

        services.AddScoped<
            IMessageReceiptService, MessageReceiptService>();

        services.AddScoped<ConversationListService>();
        services.AddScoped<MessageSyncService>();
        services.AddScoped<UnreadMessagesService>();
        services.AddScoped<MessageTypingService>();
        services.AddScoped<ConversationMuteService>();
        services.AddScoped<MessageReportService>();
        services.AddScoped<MessagingChangeDispatcher>();
        services.AddScoped<MessagingAvailabilityFilter>();

        services.AddSingleton<
            IMessageTypingStore, RedisMessageTypingStore>();

        services.AddSingleton<
            IMessagingNotificationPublisher,
            MessagingNotificationPublisher>();

        return services;
    }
}