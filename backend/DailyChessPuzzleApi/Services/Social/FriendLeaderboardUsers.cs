using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class FriendLeaderboardUsers(
    ApplicationDbContext context)
{
    public IQueryable<User> Query(int userId)
    {
        return context.Users
            .AsNoTracking()
            .Where(user => user.EmailVerified)
            .Where(user =>
                user.Id == userId ||
                context.Friendships.Any(friendship =>
                    (friendship.UserAId == userId &&
                     friendship.UserBId == user.Id)
                    ||
                    (friendship.UserBId == userId &&
                     friendship.UserAId == user.Id)))
            .Where(user =>
                !context.UserBlocks.Any(block =>
                    (block.BlockerId == userId &&
                     block.BlockedUserId == user.Id)
                    ||
                    (block.BlockerId == user.Id &&
                     block.BlockedUserId == userId)));
    }
}