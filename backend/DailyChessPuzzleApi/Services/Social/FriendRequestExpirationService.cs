using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class FriendRequestExpirationService(
    ApplicationDbContext context)
{
    public Task<int> ExpirePairAsync(
        int firstUserId,
        int secondUserId,
        DateTime nowUtc,
        CancellationToken cancellationToken = default)
    {
        var (first, second) = SocialRules.NormalizePair(
            firstUserId, secondUserId);

        return ExpireAsync(
            context.FriendRequests.Where(
                x => x.UserAId == first &&
                     x.UserBId == second),
            nowUtc,
            cancellationToken);
    }

    public Task<int> ExpireOutgoingAsync(
        int senderId,
        DateTime nowUtc,
        CancellationToken cancellationToken = default)
    {
        return ExpireAsync(
            context.FriendRequests.Where(
                x => x.SenderId == senderId),
            nowUtc,
            cancellationToken);
    }

    public Task<int> ExpireAllAsync(
        DateTime nowUtc,
        CancellationToken cancellationToken = default)
    {
        return ExpireAsync(
            context.FriendRequests,
            nowUtc,
            cancellationToken);
    }

    private static Task<int> ExpireAsync(
        IQueryable<FriendRequest> query,
        DateTime nowUtc,
        CancellationToken cancellationToken)
    {
        return query
            .Where(x =>
                x.Status == FriendRequestStatus.Pending &&
                x.ExpiresAtUtc <= nowUtc)
            .ExecuteUpdateAsync(
                setters => setters
                    .SetProperty(
                        x => x.Status,
                        FriendRequestStatus.Expired)
                    .SetProperty(
                        x => x.RespondedAtUtc,
                        (DateTime?)nowUtc),
                cancellationToken);
    }
}