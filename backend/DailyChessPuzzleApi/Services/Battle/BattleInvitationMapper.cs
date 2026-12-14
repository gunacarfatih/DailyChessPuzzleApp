using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Interfaces;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleInvitationMapper(
    IPublicIdService publicIds)
{
    public BattleInvitationDto Map(
        BattleInvitation invitation)
    {
        return new BattleInvitationDto(
            invitation.Id,
            invitation.SenderId.HasValue
                ? publicIds.Generate(
                    invitation.SenderId.Value)
                : null,
            invitation.RecipientId.HasValue
                ? publicIds.Generate(
                    invitation.RecipientId.Value)
                : null,
            invitation.MatchType,
            invitation.Status,
            invitation.DurationSeconds,
            invitation.CreatedAtUtc,
            invitation.ExpiresAtUtc,
            invitation.RespondedAtUtc,
            invitation.MatchId,
            invitation.ConversationId,
            invitation.RematchOfId,
            invitation.Version);
    }
}