using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;
using System.Text.Json;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class BattleSystemMessageWriter
{
    public async Task<bool> WriteResultAsync(
        BattleSession session,
        BattlePlayerResult firstResult,
        BattlePlayerResult secondResult,
        CancellationToken cancellationToken = default)
    {
        if (!session.InvitationId.HasValue ||
            !session.CompletedAtUtc.HasValue ||
            !session.CompletionReason.HasValue)
        {
            return false;
        }

        var invitation = await context.BattleInvitations
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.Id == session.InvitationId.Value,
                cancellationToken);

        if (invitation is null ||
            !invitation.ConversationId.HasValue ||
            invitation.MatchId != session.Id ||
            invitation.Status !=
                BattleInvitationStatus.Accepted)
        {
            return false;
        }

        var payload = new BattleResultMessagePayload(
            session.Id,
            publicIds.Generate(session.PlayerA.UserId),
            publicIds.Generate(session.PlayerB.UserId),
            session.Type,
            session.DurationSeconds,
            session.WinnerUserId.HasValue
                ? publicIds.Generate(
                    session.WinnerUserId.Value)
                : null,
            firstResult.Score,
            secondResult.Score,
            firstResult.RatingChange,
            secondResult.RatingChange,
            session.CompletionReason.Value,
            session.CompletedAtUtc.Value);

        return await WriteAsync(
            invitation.ConversationId.Value,
            session.PlayerA.UserId,
            session.PlayerB.UserId,
            session.Id,
            MessageType.BattleResult,
            JsonSerializer.Serialize(payload, Json),
            cancellationToken);
    }
}