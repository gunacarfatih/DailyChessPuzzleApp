using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Exceptions;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class SocialTransactionLocks(
    ApplicationDbContext context)
{
    public async Task LockUsersAsync(
        int firstUserId,
        int secondUserId,
        CancellationToken cancellationToken = default)
    {
        if (context.Database.CurrentTransaction is null)
        {
            throw new InvalidOperationException(
                "Social operations require a transaction.");
        }

        var (first, second) = SocialRules.NormalizePair(
            firstUserId, secondUserId);

        var users = await context.Users
            .FromSqlInterpolated($"""
                SELECT *
                FROM "Users"
                WHERE "Id" IN ({first}, {second})
                ORDER BY "Id"
                FOR UPDATE
                """)
            .AsNoTracking()
            .ToListAsync(cancellationToken);

        if (users.Count != 2 ||
            users.Any(x => !x.EmailVerified))
        {
            throw new AppException(
                404, "SOCIAL_USER_NOT_FOUND");
        }
    }
}