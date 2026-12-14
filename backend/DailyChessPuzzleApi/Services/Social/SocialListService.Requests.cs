using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Social;

public sealed partial class SocialListService
{
    public Task<SocialPage<FriendRequestListItem>>
        GetIncomingRequestsAsync(
            int userId,
            int page = 1,
            int pageSize = 20,
            CancellationToken cancellationToken = default)
    {
        return GetRequestsAsync(
            userId,
            true,
            page,
            pageSize,
            cancellationToken);
    }

    public Task<SocialPage<FriendRequestListItem>>
        GetOutgoingRequestsAsync(
            int userId,
            int page = 1,
            int pageSize = 20,
            CancellationToken cancellationToken = default)
    {
        return GetRequestsAsync(
            userId,
            false,
            page,
            pageSize,
            cancellationToken);
    }

    private async Task<SocialPage<FriendRequestListItem>>
        GetRequestsAsync(
            int userId,
            bool incoming,
            int page,
            int pageSize,
            CancellationToken cancellationToken)
    {
        SocialPagination.Validate(page, pageSize);

        var now = DateTime.UtcNow;

        var query =
            from request in context.FriendRequests.AsNoTracking()

            where request.Status == FriendRequestStatus.Pending &&
                  request.ExpiresAtUtc > now

            where incoming
                ? request.RecipientId == userId
                : request.SenderId == userId

            let otherUserId = incoming
                ? request.SenderId
                : request.RecipientId

            join user in context.Users.AsNoTracking()
                on otherUserId equals user.Id

            where user.EmailVerified

            where !context.UserBlocks.Any(b =>
                (b.BlockerId == userId &&
                 b.BlockedUserId == user.Id)
                ||
                (b.BlockerId == user.Id &&
                 b.BlockedUserId == userId))

            orderby request.CreatedAtUtc descending,
                    request.Id descending

            select new
            {
                request.Id,
                request.Status,
                request.CreatedAtUtc,
                request.ExpiresAtUtc,
                UserId = user.Id,
                user.Username,
                user.CountryCode
            };

        var rows = await query
            .Skip((page - 1) * pageSize)
            .Take(pageSize + 1)
            .ToListAsync(cancellationToken);

        var items = rows.Select(x =>
            new FriendRequestListItem(
                x.Id,
                mapper.Map(
                    x.UserId,
                    x.Username,
                    x.CountryCode),
                x.Status,
                x.CreatedAtUtc,
                x.ExpiresAtUtc))
            .ToList();

        return SocialPagination.Create(
            items, page, pageSize);
    }
}