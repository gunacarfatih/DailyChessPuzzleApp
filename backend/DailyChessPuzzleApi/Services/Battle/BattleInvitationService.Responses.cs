using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Battle;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class BattleInvitationService
{
    public Task<BattleInvitationDto> AcceptAsync(
        int userId,
        Guid invitationId,
        CancellationToken cancellationToken = default)
        => RespondAsync(
            userId,
            invitationId,
            BattleInvitationStatus.Accepted,
            cancellationToken);

    public Task<BattleInvitationDto> RejectAsync(
        int userId,
        Guid invitationId,
        CancellationToken cancellationToken = default)
        => RespondAsync(
            userId,
            invitationId,
            BattleInvitationStatus.Rejected,
            cancellationToken);

    public Task<BattleInvitationDto> CancelAsync(
        int userId,
        Guid invitationId,
        CancellationToken cancellationToken = default)
        => RespondAsync(
            userId,
            invitationId,
            BattleInvitationStatus.Cancelled,
            cancellationToken);

    private async Task<BattleInvitationDto> RespondAsync(
        int userId,
        Guid invitationId,
        BattleInvitationStatus targetStatus,
        CancellationToken cancellationToken)
    {
        var snapshot = await context.BattleInvitations
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.Id == invitationId,
                cancellationToken);

        if (snapshot is null ||
            !snapshot.SenderId.HasValue ||
            !snapshot.RecipientId.HasValue ||
            !BattleInvitationRules.CanRespond(
                snapshot, userId, targetStatus))
        {
            throw new AppException(
                404, "BATTLE_INVITATION_NOT_FOUND");
        }

        var senderId = snapshot.SenderId.Value;
        var recipientId = snapshot.RecipientId.Value;

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await locks.LockUsersAsync(
            senderId,
            recipientId,
            cancellationToken);

        var invitation = await context.BattleInvitations
            .FromSqlInterpolated($"""
                SELECT *
                FROM "BattleInvitations"
                WHERE "Id" = {invitationId}
                FOR UPDATE
                """)
            .SingleAsync(cancellationToken);

        if (invitation.Status == targetStatus)
        {
            await transaction.CommitAsync(
                cancellationToken);

            return mapper.Map(invitation);
        }

        var now = DateTime.UtcNow;

        if (!BattleInvitationRules.IsPending(
            invitation, now))
        {
            if (invitation.Status ==
                BattleInvitationStatus.Pending)
            {
                BattleInvitationRules.Transition(
                    invitation,
                    BattleInvitationStatus.Expired,
                    now);

                await context.SaveChangesAsync(
                    cancellationToken);

                await transaction.CommitAsync(
                    cancellationToken);
            }

            throw new AppException(
                409, "BATTLE_INVITATION_NOT_PENDING");
        }

        if (targetStatus ==
            BattleInvitationStatus.Accepted)
        {
            await access.EnsureAllowedAsync(
                senderId,
                recipientId,
                invitation.ConversationId,
                cancellationToken);

            var firstRating = await profiles.GetRatingAsync(
                senderId,
                cancellationToken);

            var secondRating = await profiles.GetRatingAsync(
                recipientId,
                cancellationToken);

            var session = await factory.CreateAsync(
                senderId,
                firstRating,
                recipientId,
                secondRating,
                invitation.DurationSeconds,
                invitation.MatchType,
                invitation.Id,
                invitation.RematchOfId,
                cancellationToken);

            if (session is null)
            {
                throw new AppException(
                    409, "BATTLE_PUZZLE_POOL_EXHAUSTED");
            }

            if (DateTime.UtcNow >= invitation.ExpiresAtUtc)
            {
                throw new AppException(
                    409, "BATTLE_INVITATION_EXPIRED");
            }

            await reservations.ReserveAsync(
                session,
                cancellationToken);

            invitation.MatchId = session.Id;

            BattleInvitationRules.Transition(
                invitation,
                targetStatus,
                DateTime.UtcNow);

            await context.SaveChangesAsync(
                cancellationToken);

            var result = await sessions.CreateAsync(
                session,
                cancellationToken);

            if (result != BattleUpdateResult.Success)
            {
                throw new AppException(
                    409, "BATTLE_PLAYER_BUSY");
            }

            await transaction.CommitAsync(
                cancellationToken);

            return mapper.Map(invitation);
        }

        BattleInvitationRules.Transition(
            invitation,
            targetStatus,
            now);

        await context.SaveChangesAsync(
            cancellationToken);

        await transaction.CommitAsync(
            cancellationToken);

        return mapper.Map(invitation);
    }
}