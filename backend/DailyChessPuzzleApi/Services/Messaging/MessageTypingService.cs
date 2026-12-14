using DailyChessPuzzleApi.Services.Social;
using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class MessageTypingService(
    ConversationQueries conversations,
    MessagingAccessPolicy accessPolicy,
    SocialRelationshipQueries relationships,
    IMessageTypingStore store,
    IMessagingNotificationPublisher notifications,
    IOptions<MessagingSettings> options,
    ILogger<MessageTypingService> logger)
{
    public async Task UpdateAsync(
        int userId,
        Guid conversationId,
        bool isTyping,
        CancellationToken cancellationToken = default)
    {
        var conversation = await conversations.GetOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

        var otherUserId = MessagingRules.GetOtherUserId(
            conversation,
            userId);

        if (!otherUserId.HasValue)
            return;

        if (isTyping)
        {
            if (conversation.Status != ConversationStatus.Active)
                return;

            var access = await accessPolicy.GetAccessAsync(
                userId,
                otherUserId.Value,
                true,
                cancellationToken);

            if (access != MessagingAccessResult.Direct)
                return;
        }

        try
        {
            var changed = await store.SetAsync(
                conversationId,
                userId,
                isTyping);

            if (changed &&
                !await relationships.IsBlockedAsync(
                    userId,
                    otherUserId.Value,
                    cancellationToken))
            {
                await notifications.PublishAsync(
                    otherUserId.Value,
                    conversationId,
                    MessagingEventType.TypingChanged,
                    cancellationToken);
            }
        }
        catch (RedisException exception)
        {
            logger.LogDebug(
                exception,
                "Typing indicator temporarily unavailable.");
        }
    }

    public async Task<TypingStatusResponse> GetAsync(
        int userId,
        Guid conversationId,
        CancellationToken cancellationToken = default)
    {
        var conversation = await conversations.GetOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

        var otherUserId = MessagingRules.GetOtherUserId(
            conversation,
            userId);

        if (!otherUserId.HasValue ||
            conversation.Status != ConversationStatus.Active)
        {
            return Inactive(conversationId);
        }

        var access = await accessPolicy.GetAccessAsync(
            otherUserId.Value,
            userId,
            true,
            cancellationToken);

        if (access != MessagingAccessResult.Direct)
            return Inactive(conversationId);

        try
        {
            var typing = await store.GetAsync(
                conversationId,
                otherUserId.Value);

            return new TypingStatusResponse(
                conversationId,
                typing,
                typing
                    ? options.Value.TypingIndicatorTtlSeconds
                    : 0);
        }
        catch (RedisException exception)
        {
            logger.LogDebug(
                exception,
                "Typing status temporarily unavailable.");

            return Inactive(conversationId);
        }
    }

    private static TypingStatusResponse Inactive(
        Guid conversationId)
        => new(conversationId, false, 0);
}