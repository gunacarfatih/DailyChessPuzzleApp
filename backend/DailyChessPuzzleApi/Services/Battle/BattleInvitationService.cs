using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class BattleInvitationService(
    ApplicationDbContext context,
    SocialTransactionLocks locks,
    BattleInvitationAccessPolicy access,
    BattleInvitationExpirationService expiration,
    BattleInvitationMapper mapper,
    BattleSystemMessageWriter systemMessages,
    BattleRatingQuotaService quota,
    BattleProfileService profiles,
    BattleSessionFactory factory,
    BattleMatchReservationService reservations,
    IBattleSessionStore sessions,
    IOptions<BattleSettings> options,
    BattleInvitationExpirationSignal? expirationSignal = null)
{
    public async Task<BattleInvitationDto> SendAsync(
        int senderId,
        int recipientId,
        BattleInvitationRequest request,
        CancellationToken cancellationToken = default)
    {
        if (!BattleMatchTypeRules.IsValidInvitationType(
                request.MatchType) ||
            !options.Value.AllowedDurationSeconds
                .Contains(request.DurationSeconds))
        {
            throw new AppException(
                400, "BATTLE_INVALID_INVITATION");
        }

        if (senderId == recipientId)
        {
            throw new AppException(
                400, "BATTLE_SELF_INVITATION");
        }

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await locks.LockUsersAsync(
            senderId,
            recipientId,
            cancellationToken);

        await access.EnsureAllowedAsync(
            senderId,
            recipientId,
            request.ConversationId,
            cancellationToken);

        var now = DateTime.UtcNow;

        await expiration.ExpireAsync(
            now,
            senderId,
            cancellationToken);

        var existing = await context.BattleInvitations
            .AsNoTracking()
            .SingleOrDefaultAsync(x =>
                x.SenderId == senderId &&
                x.Status == BattleInvitationStatus.Pending,
                cancellationToken);

        if (existing is not null)
        {
            if (existing.RecipientId == recipientId &&
                existing.MatchType == request.MatchType &&
                existing.DurationSeconds ==
                    request.DurationSeconds &&
                existing.ConversationId ==
                    request.ConversationId &&
                existing.RematchOfId ==
                    request.RematchOfId)
            {
                await transaction.CommitAsync(
                    cancellationToken);

                return mapper.Map(existing);
            }

            throw new AppException(
                409, "BATTLE_INVITATION_ALREADY_PENDING");
        }

        if (request.MatchType ==
            BattleMatchType.RankedFriendly)
        {
            await quota.EnsureAvailableAsync(
                senderId,
                recipientId,
                DateOnly.FromDateTime(now),
                cancellationToken: cancellationToken);
        }

        if (request.RematchOfId.HasValue)
        {
            await ValidateRematchAsync(
                senderId,
                recipientId,
                request.RematchOfId.Value,
                cancellationToken);
        }

        var invitation = new BattleInvitation
        {
            Id = Guid.NewGuid(),
            SenderId = senderId,
            RecipientId = recipientId,
            MatchType = request.MatchType,
            DurationSeconds = request.DurationSeconds,
            ConversationId = request.ConversationId,
            RematchOfId = request.RematchOfId,
            Status = BattleInvitationStatus.Pending,
            CreatedAtUtc = now,
            ExpiresAtUtc = now.AddSeconds(
                options.Value.InvitationExpirationSeconds)
        };

        context.BattleInvitations.Add(invitation);

        await context.SaveChangesAsync(
            cancellationToken);

        await systemMessages.WriteInvitationAsync(
            invitation,
            cancellationToken);

        await transaction.CommitAsync(
            cancellationToken);

        expirationSignal?.Notify();

        return mapper.Map(invitation);
    }

    private async Task ValidateRematchAsync(
        int firstUserId,
        int secondUserId,
        Guid matchId,
        CancellationToken cancellationToken)
    {
        var valid = await context.BattleMatches
            .AsNoTracking()
            .AnyAsync(x =>
                x.Id == matchId &&
                x.Status == BattleMatchStatus.Completed &&
                (
                    (x.PlayerAId == firstUserId &&
                     x.PlayerBId == secondUserId) ||
                    (x.PlayerAId == secondUserId &&
                     x.PlayerBId == firstUserId)
                ),
                cancellationToken);

        if (!valid)
        {
            throw new AppException(
                404, "BATTLE_REMATCH_NOT_FOUND");
        }
    }
}
