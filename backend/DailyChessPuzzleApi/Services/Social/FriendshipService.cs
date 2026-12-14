using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Social;

public sealed partial class FriendshipService(
    ApplicationDbContext context,
    SocialTransactionLocks locks,
    SocialRelationshipQueries relationships)
    : IFriendshipService
{
    public async Task RemoveAsync(
        int userId,
        int friendId,
        CancellationToken cancellationToken = default)
    {
        ValidateTarget(userId, friendId);

        var (first, second) =
            SocialRules.NormalizePair(userId, friendId);

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await locks.LockUsersAsync(
            userId, friendId, cancellationToken);

        await context.Friendships
            .Where(x =>
                x.UserAId == first &&
                x.UserBId == second)
            .ExecuteDeleteAsync(cancellationToken);

        await DailyChessPuzzleApi.Services.Battle
            .BattleRelationshipCleanup.CancelPendingInvitationsAsync(
                context,
                userId,
                friendId,
                DateTime.UtcNow,
                cancellationToken);

        await transaction.CommitAsync(cancellationToken);
    }

    public async Task BlockAsync(
        int userId,
        int targetUserId,
        CancellationToken cancellationToken = default)
    {
        ValidateTarget(userId, targetUserId);

        var (first, second) =
            SocialRules.NormalizePair(
                userId, targetUserId);

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await locks.LockUsersAsync(
            userId, targetUserId, cancellationToken);

        var now = DateTime.UtcNow;

        var alreadyBlocked =
            await context.UserBlocks.AnyAsync(
                x => x.BlockerId == userId &&
                     x.BlockedUserId == targetUserId,
                cancellationToken);

        if (!alreadyBlocked)
        {
            context.UserBlocks.Add(new UserBlock
            {
                BlockerId = userId,
                BlockedUserId = targetUserId,
                CreatedAtUtc = now
            });
        }

        await context.Friendships
            .Where(x =>
                x.UserAId == first &&
                x.UserBId == second)
            .ExecuteDeleteAsync(cancellationToken);

        await context.FriendRequests
            .Where(x =>
                x.UserAId == first &&
                x.UserBId == second &&
                x.Status == FriendRequestStatus.Pending &&
                x.ExpiresAtUtc <= now)
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.Status,
                        FriendRequestStatus.Expired)
                    .SetProperty(
                        x => x.RespondedAtUtc,
                        (DateTime?)now),
                cancellationToken);

        await context.FriendRequests
            .Where(x =>
                x.UserAId == first &&
                x.UserBId == second &&
                x.Status == FriendRequestStatus.Pending)
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.Status,
                        FriendRequestStatus.Cancelled)
                    .SetProperty(
                        x => x.RespondedAtUtc,
                        (DateTime?)now),
                cancellationToken);

        await DailyChessPuzzleApi.Services.Battle
            .BattleRelationshipCleanup.CancelPendingInvitationsAsync(
                context,
                userId,
                targetUserId,
                now,
                cancellationToken);

        await DailyChessPuzzleApi.Services.Messaging
            .MessagingRelationshipCleanup.OnBlockedAsync(
                context,
                userId,
                targetUserId,
                now,
                cancellationToken);

        await context.SaveChangesAsync(cancellationToken);

        await transaction.CommitAsync(cancellationToken);
    }

    public async Task UnblockAsync(
        int userId,
        int targetUserId,
        CancellationToken cancellationToken = default)
    {
        ValidateTarget(userId, targetUserId);

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await locks.LockUsersAsync(
            userId, targetUserId, cancellationToken);

        await context.UserBlocks
            .Where(x =>
                x.BlockerId == userId &&
                x.BlockedUserId == targetUserId)
            .ExecuteDeleteAsync(cancellationToken);

        await transaction.CommitAsync(cancellationToken);
    }

    public async Task<IReadOnlyList<BlockedUserEntry>>
        GetBlockedUsersAsync(
            int userId,
            int page = 1,
            int pageSize = 20,
            CancellationToken cancellationToken = default)
    {
        if (page < 1 ||
            page > 100000 ||
            pageSize < 1 ||
            pageSize > 50)
        {
            throw new AppException(
                400, "INVALID_SOCIAL_PAGINATION");
        }

        return await context.UserBlocks
            .AsNoTracking()
            .Where(x => x.BlockerId == userId)
            .OrderByDescending(x => x.CreatedAtUtc)
            .ThenBy(x => x.BlockedUserId)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(x => new BlockedUserEntry(
                x.BlockedUserId,
                x.CreatedAtUtc))
            .ToListAsync(cancellationToken);
    }

    private static void ValidateTarget(
        int userId,
        int targetUserId)
    {
        if (userId <= 0 ||
            targetUserId <= 0 ||
            userId == targetUserId)
        {
            throw new AppException(
                400, "INVALID_SOCIAL_TARGET");
        }
    }
}