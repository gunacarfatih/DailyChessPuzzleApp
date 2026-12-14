using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Social;

public sealed partial class FriendRequestService
{
    public Task<FriendRequestResponse> AcceptAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default)
    {
        return RespondAsync(
            userId,
            requestId,
            FriendRequestStatus.Accepted,
            cancellationToken);
    }

    public Task<FriendRequestResponse> RejectAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default)
    {
        return RespondAsync(
            userId,
            requestId,
            FriendRequestStatus.Rejected,
            cancellationToken);
    }

    public Task<FriendRequestResponse> CancelAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default)
    {
        return RespondAsync(
            userId,
            requestId,
            FriendRequestStatus.Cancelled,
            cancellationToken);
    }

    private async Task<FriendRequestResponse> RespondAsync(
        int userId,
        Guid requestId,
        FriendRequestStatus targetStatus,
        CancellationToken cancellationToken)
    {
        if (requestId == Guid.Empty)
        {
            throw new AppException(
                400, "INVALID_FRIEND_REQUEST_ID");
        }

        var snapshot = await context.FriendRequests
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.Id == requestId,
                cancellationToken);

        if (snapshot is null ||
            !CanRespond(snapshot, userId, targetStatus))
        {
            throw new AppException(
                404, "FRIEND_REQUEST_NOT_FOUND");
        }

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await locks.LockUsersAsync(
            snapshot.SenderId,
            snapshot.RecipientId,
            cancellationToken);

        var request = await context.FriendRequests
            .FromSqlInterpolated($"""
                SELECT *
                FROM "FriendRequests"
                WHERE "Id" = {requestId}
                FOR UPDATE
                """)
            .SingleOrDefaultAsync(cancellationToken);

        if (request is null ||
            !CanRespond(request, userId, targetStatus))
        {
            throw new AppException(
                404, "FRIEND_REQUEST_NOT_FOUND");
        }

        await context.Entry(request)
            .ReloadAsync(cancellationToken);

        if (request.Status == targetStatus)
        {
            await transaction.CommitAsync(
                cancellationToken);

            return ToResponse(request);
        }

        if (request.Status != FriendRequestStatus.Pending)
        {
            throw new AppException(
                409, "FRIEND_REQUEST_NOT_PENDING");
        }

        var now = DateTime.UtcNow;

        if (request.ExpiresAtUtc <= now)
        {
            request.Status = FriendRequestStatus.Expired;
            request.RespondedAtUtc = now;

            await context.SaveChangesAsync(cancellationToken);

            await transaction.CommitAsync(cancellationToken);

            throw new AppException(
                409, "FRIEND_REQUEST_EXPIRED");
        }

        if (targetStatus == FriendRequestStatus.Accepted)
        {
            await AcceptCoreAsync(
                request, now, cancellationToken);
        }

        request.Status = targetStatus;
        request.RespondedAtUtc = now;

        await context.SaveChangesAsync(cancellationToken);

        await transaction.CommitAsync(cancellationToken);

        return ToResponse(request);
    }

    private async Task AcceptCoreAsync(
        FriendRequest request,
        DateTime nowUtc,
        CancellationToken cancellationToken)
    {
        if (await relationships.IsBlockedAsync(
                request.SenderId,
                request.RecipientId,
                cancellationToken))
        {
            throw new AppException(
                403, "FRIEND_REQUEST_NOT_ALLOWED");
        }

        if (await relationships.AreFriendsAsync(
                request.SenderId,
                request.RecipientId,
                cancellationToken))
        {
            return;
        }

        if (await relationships.CountFriendsAsync(
                request.SenderId,
                cancellationToken)
                >= _settings.MaximumFriends ||
            await relationships.CountFriendsAsync(
                request.RecipientId,
                cancellationToken)
                >= _settings.MaximumFriends)
        {
            throw new AppException(
                409, "FRIEND_LIMIT_REACHED");
        }

        context.Friendships.Add(new Friendship
        {
            UserAId = request.UserAId,
            UserBId = request.UserBId,
            CreatedAtUtc = nowUtc
        });
    }

    private static bool CanRespond(
        FriendRequest request,
        int userId,
        FriendRequestStatus targetStatus)
    {
        return targetStatus switch
        {
            FriendRequestStatus.Cancelled =>
                request.SenderId == userId,

            FriendRequestStatus.Accepted or
            FriendRequestStatus.Rejected =>
                request.RecipientId == userId,

            _ => false
        };
    }
}