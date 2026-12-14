using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class SocialRelationshipQueries(
    ApplicationDbContext context)
{
    public Task<bool> AreFriendsAsync(
        int firstUserId,
        int secondUserId,
        CancellationToken cancellationToken = default)
    {
        if (firstUserId == secondUserId)
            return Task.FromResult(false);

        var (first, second) = SocialRules.NormalizePair(
            firstUserId, secondUserId);

        return context.Friendships.AnyAsync(
            x => x.UserAId == first &&
                 x.UserBId == second,
            cancellationToken);
    }

    public Task<bool> IsBlockedAsync(
        int firstUserId,
        int secondUserId,
        CancellationToken cancellationToken = default)
    {
        return context.UserBlocks.AnyAsync(
            x =>
                (x.BlockerId == firstUserId &&
                 x.BlockedUserId == secondUserId)
                ||
                (x.BlockerId == secondUserId &&
                 x.BlockedUserId == firstUserId),
            cancellationToken);
    }

    public Task<int> CountFriendsAsync(
        int userId,
        CancellationToken cancellationToken = default)
    {
        return context.Friendships.CountAsync(
            x => x.UserAId == userId ||
                 x.UserBId == userId,
            cancellationToken);
    }

    public async Task<SocialPrivacySettings> GetPrivacyAsync(
        int userId,
        CancellationToken cancellationToken = default)
    {
        return await context.SocialPrivacySettings
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.UserId == userId,
                cancellationToken)
            ?? new SocialPrivacySettings
            {
                UserId = userId
            };
    }
}