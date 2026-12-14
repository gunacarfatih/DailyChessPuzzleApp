using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public static class BattleInvitationRules
{
    public static bool IsPending(
        BattleInvitation invitation,
        DateTime nowUtc)
    {
        return invitation.Status ==
            BattleInvitationStatus.Pending &&
            nowUtc < invitation.ExpiresAtUtc;
    }

    public static bool CanRespond(
        BattleInvitation invitation,
        int userId,
        BattleInvitationStatus targetStatus)
    {
        return targetStatus switch
        {
            BattleInvitationStatus.Accepted =>
                invitation.RecipientId == userId,

            BattleInvitationStatus.Rejected =>
                invitation.RecipientId == userId,

            BattleInvitationStatus.Cancelled =>
                invitation.SenderId == userId,

            _ => false
        };
    }

    public static void Transition(
        BattleInvitation invitation,
        BattleInvitationStatus status,
        DateTime nowUtc)
    {
        if (invitation.Status !=
            BattleInvitationStatus.Pending)
        {
            throw new InvalidOperationException(
                "Invitation is not pending.");
        }

        if (status == BattleInvitationStatus.Pending ||
            !Enum.IsDefined(status))
        {
            throw new ArgumentOutOfRangeException(
                nameof(status));
        }

        if (status == BattleInvitationStatus.Accepted &&
            invitation.MatchId is null)
        {
            throw new InvalidOperationException(
                "Accepted invitation requires a match.");
        }

        invitation.Status = status;
        invitation.RespondedAtUtc = nowUtc;
        invitation.Version++;
    }
}