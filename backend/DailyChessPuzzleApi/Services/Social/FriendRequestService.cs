using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Social;

public sealed partial class FriendRequestService(
    ApplicationDbContext context,
    SocialTransactionLocks locks,
    SocialRelationshipQueries relationships,
    FriendRequestExpirationService expiration,
    IOptions<SocialSettings> options)
    : IFriendRequestService
{
    private readonly SocialSettings _settings = options.Value;

    public async Task<FriendRequestResponse> SendAsync(
        int senderId,
        int recipientId,
        CancellationToken cancellationToken = default)
    {
        if (senderId <= 0 ||
            recipientId <= 0 ||
            senderId == recipientId)
        {
            throw new AppException(
                400, "INVALID_FRIEND_REQUEST_TARGET");
        }

        var (first, second) = SocialRules.NormalizePair(
            senderId, recipientId);

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await locks.LockUsersAsync(
            senderId,
            recipientId,
            cancellationToken);

        var now = DateTime.UtcNow;

        if (await relationships.IsBlockedAsync(
                senderId, recipientId, cancellationToken))
        {
            throw new AppException(
                403, "FRIEND_REQUEST_NOT_ALLOWED");
        }

        if (await relationships.AreFriendsAsync(
                senderId, recipientId, cancellationToken))
        {
            throw new AppException(
                409, "ALREADY_FRIENDS");
        }

        var privacy = await relationships.GetPrivacyAsync(
            recipientId, cancellationToken);

        if (privacy.FriendRequests != SocialAudience.Everyone)
        {
            throw new AppException(
                403, "FRIEND_REQUEST_NOT_ALLOWED");
        }

        await expiration.ExpirePairAsync(
            senderId, recipientId, now, cancellationToken);

        var pending = await context.FriendRequests
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.UserAId == first &&
                     x.UserBId == second &&
                     x.Status == FriendRequestStatus.Pending,
                cancellationToken);

        if (pending is not null)
        {
            if (pending.SenderId == senderId)
            {
                await transaction.CommitAsync(
                    cancellationToken);

                return ToResponse(pending);
            }

            throw new AppException(
                409, "INCOMING_FRIEND_REQUEST_EXISTS");
        }

        var retryThreshold = now.AddDays(
            -_settings.RejectedRequestCooldownDays);

        var recentlyRejected = await context.FriendRequests
            .AnyAsync(
                x => x.SenderId == senderId &&
                     x.RecipientId == recipientId &&
                     x.Status == FriendRequestStatus.Rejected &&
                     x.RespondedAtUtc > retryThreshold,
                cancellationToken);

        if (recentlyRejected)
        {
            throw new AppException(
                429, "FRIEND_REQUEST_RETRY_COOLDOWN");
        }

        if (await relationships.CountFriendsAsync(
                senderId, cancellationToken)
                >= _settings.MaximumFriends ||
            await relationships.CountFriendsAsync(
                recipientId, cancellationToken)
                >= _settings.MaximumFriends)
        {
            throw new AppException(
                409, "FRIEND_LIMIT_REACHED");
        }

        var outgoingCount = await context.FriendRequests
            .CountAsync(
                x => x.SenderId == senderId &&
                     x.Status == FriendRequestStatus.Pending &&
                     x.ExpiresAtUtc > now,
                cancellationToken);

        if (outgoingCount >=
            _settings.MaximumOutgoingPendingRequests)
        {
            throw new AppException(
                429, "FRIEND_REQUEST_LIMIT_REACHED");
        }

        var request = new FriendRequest
        {
            Id = Guid.NewGuid(),
            SenderId = senderId,
            RecipientId = recipientId,
            UserAId = first,
            UserBId = second,
            Status = FriendRequestStatus.Pending,
            CreatedAtUtc = now,
            ExpiresAtUtc = now.AddDays(
                _settings.FriendRequestExpirationDays)
        };

        context.FriendRequests.Add(request);

        await context.SaveChangesAsync(cancellationToken);

        await transaction.CommitAsync(cancellationToken);

        return ToResponse(request);
    }

    private static FriendRequestResponse ToResponse(
        FriendRequest request)
    {
        return new FriendRequestResponse(
            request.Id,
            request.Status,
            request.CreatedAtUtc,
            request.ExpiresAtUtc,
            request.RespondedAtUtc);
    }
}