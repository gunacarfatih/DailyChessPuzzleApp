using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class BattleSystemMessageWriter(
    ApplicationDbContext context,
    SocialRelationshipQueries relationships,
    IPublicIdService publicIds)
{
    private static readonly JsonSerializerOptions Json =
        new(JsonSerializerDefaults.Web);

    public async Task<bool> WriteInvitationAsync(
        BattleInvitation invitation,
        CancellationToken cancellationToken = default)
    {
        if (!invitation.ConversationId.HasValue ||
            !invitation.SenderId.HasValue ||
            !invitation.RecipientId.HasValue)
        {
            return false;
        }

        var payload = new BattleInvitationMessagePayload(
            invitation.Id,
            publicIds.Generate(invitation.SenderId.Value),
            publicIds.Generate(invitation.RecipientId.Value),
            invitation.MatchType,
            invitation.DurationSeconds,
            invitation.ExpiresAtUtc);

        return await WriteAsync(
            invitation.ConversationId.Value,
            invitation.SenderId.Value,
            invitation.RecipientId.Value,
            invitation.Id,
            MessageType.BattleInvite,
            JsonSerializer.Serialize(payload, Json),
            cancellationToken);
    }

    private async Task<bool> WriteAsync(
        Guid conversationId,
        int firstUserId,
        int secondUserId,
        Guid eventId,
        MessageType type,
        string payload,
        CancellationToken cancellationToken)
    {
        if (context.Database.CurrentTransaction is null)
        {
            throw new InvalidOperationException(
                "Battle system message requires a transaction.");
        }

        if (type is not
            (MessageType.BattleInvite or
             MessageType.BattleResult))
        {
            throw new ArgumentOutOfRangeException(
                nameof(type));
        }

        if (await relationships.IsBlockedAsync(
            firstUserId,
            secondUserId,
            cancellationToken))
        {
            return false;
        }

        var conversation = await context.Conversations
            .FromSqlInterpolated($"""
                SELECT *
                FROM "Conversations"
                WHERE "Id" = {conversationId}
                FOR UPDATE
                """)
            .SingleOrDefaultAsync(cancellationToken);

        if (conversation is not null)
        {
            await context.Entry(conversation)
                .ReloadAsync(cancellationToken);
        }

        if (conversation is null ||
            conversation.Status != ConversationStatus.Active)
        {
            return false;
        }

        var validPair =
            (conversation.UserAId == firstUserId &&
             conversation.UserBId == secondUserId) ||
            (conversation.UserAId == secondUserId &&
             conversation.UserBId == firstUserId);

        if (!validPair)
            return false;

        var messageId = BattleSystemMessageId.Create(
            conversationId,
            eventId,
            type.ToString());

        var exists = await context.Messages
            .AsNoTracking()
            .AnyAsync(
                x => x.Id == messageId,
                cancellationToken);

        if (exists)
            return false;

        var now = DateTime.UtcNow;

        conversation.LastMessageSequence++;
        conversation.LastMessageAtUtc = now;
        conversation.UpdatedAtUtc = now;

        context.Messages.Add(new Message
        {
            Id = messageId,
            ConversationId = conversationId,
            SenderId = null,
            ClientMessageId = messageId,
            Sequence = conversation.LastMessageSequence,
            Type = type,
            Content = null,
            SystemPayloadJson = payload,
            OriginalContentFingerprint =
                Convert.ToHexString(
                    SHA256.HashData(
                        Encoding.UTF8.GetBytes(payload))),
            CreatedAtUtc = now,
            Version = 0
        });

        await context.SaveChangesAsync(
            cancellationToken);

        return true;
    }
}