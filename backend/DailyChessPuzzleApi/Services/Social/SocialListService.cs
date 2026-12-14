using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Social;

public sealed partial class SocialListService(
    ApplicationDbContext context,
    SocialUserMapper mapper)
{
    public async Task<SocialPage<FriendListItem>>
        GetFriendsAsync(
            int userId,
            int page = 1,
            int pageSize = 20,
            CancellationToken cancellationToken = default)
    {
        SocialPagination.Validate(page, pageSize);

        var query =
            from friendship in context.Friendships.AsNoTracking()
            where friendship.UserAId == userId ||
                  friendship.UserBId == userId

            let friendId = friendship.UserAId == userId
                ? friendship.UserBId
                : friendship.UserAId

            join user in context.Users.AsNoTracking()
                on friendId equals user.Id

            where user.EmailVerified

            where !context.UserBlocks.Any(b =>
                (b.BlockerId == userId &&
                 b.BlockedUserId == user.Id)
                ||
                (b.BlockerId == user.Id &&
                 b.BlockedUserId == userId))

            orderby user.NormalizedUsername, user.Id

            select new
            {
                user.Id,
                user.Username,
                user.CountryCode,
                friendship.CreatedAtUtc
            };

        var rows = await query
            .Skip((page - 1) * pageSize)
            .Take(pageSize + 1)
            .ToListAsync(cancellationToken);

        var items = rows.Select(x =>
            new FriendListItem(
                mapper.Map(
                    x.Id, x.Username, x.CountryCode),
                x.CreatedAtUtc))
            .ToList();

        return SocialPagination.Create(
            items, page, pageSize);
    }

    public async Task<SocialPage<BlockedUserDto>>
        GetBlockedUsersAsync(
            int userId,
            int page = 1,
            int pageSize = 20,
            CancellationToken cancellationToken = default)
    {
        SocialPagination.Validate(page, pageSize);

        var query =
            from block in context.UserBlocks.AsNoTracking()
            where block.BlockerId == userId

            join user in context.Users.AsNoTracking()
                on block.BlockedUserId equals user.Id

            orderby block.CreatedAtUtc descending, user.Id

            select new
            {
                user.Id,
                user.Username,
                user.CountryCode,
                block.CreatedAtUtc
            };

        var rows = await query
            .Skip((page - 1) * pageSize)
            .Take(pageSize + 1)
            .ToListAsync(cancellationToken);

        var items = rows.Select(x =>
            new BlockedUserDto(
                mapper.Map(
                    x.Id, x.Username, x.CountryCode),
                x.CreatedAtUtc))
            .ToList();

        return SocialPagination.Create(
            items, page, pageSize);
    }
}