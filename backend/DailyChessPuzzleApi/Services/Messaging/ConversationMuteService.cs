using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class ConversationMuteService(
    ApplicationDbContext context,
    ConversationQueries conversations,
    MessageQueries messages,
    IMessagingNotificationPublisher notifications)
{
    public async Task<ConversationMuteResponse> UpdateAsync(
        int userId,
        Guid conversationId,
        UpdateConversationMuteRequest request,
        CancellationToken cancellationToken = default)
    {
        var now = DateTime.UtcNow;

        var mutedUntil = request.IsMuted
            ? request.MutedUntilUtc?.UtcDateTime
            : null;

        if (mutedUntil.HasValue &&
            mutedUntil.Value <= now)
        {
            throw new AppException(
                400, "INVALID_MUTE_EXPIRATION");
        }

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await conversations.LockOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

        var member = await messages.LockMemberAsync(
            conversationId,
            userId,
            cancellationToken);

        var changed =
            member.IsMuted != request.IsMuted ||
            member.MutedUntilUtc != mutedUntil;

        if (changed)
        {
            member.IsMuted = request.IsMuted;
            member.MutedUntilUtc = mutedUntil;
            member.UpdatedAtUtc = now;

            await context.SaveChangesAsync(
                cancellationToken);
        }

        await transaction.CommitAsync(
            cancellationToken);

        if (changed)
        {
            await notifications.PublishAsync(
                userId,
                conversationId,
                MessagingEventType.ConversationChanged,
                CancellationToken.None);
        }

        return new ConversationMuteResponse(
            conversationId,
            member.IsMuted,
            member.MutedUntilUtc);
    }
}