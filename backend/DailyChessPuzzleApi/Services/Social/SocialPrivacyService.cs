using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class SocialPrivacyService(
    ApplicationDbContext context,
    SocialRelationshipQueries relationships)
{
    public async Task<SocialPrivacyDto> GetAsync(
        int userId,
        CancellationToken cancellationToken = default)
    {
        var settings = await relationships.GetPrivacyAsync(
            userId, cancellationToken);

        return ToResponse(settings);
    }

    public async Task<SocialPrivacyDto> UpdateAsync(
        int userId,
        SocialPrivacyDto request,
        CancellationToken cancellationToken = default)
    {
        var candidate = new SocialPrivacySettings
        {
            UserId = userId,
            FriendRequests = request.FriendRequests,
            Messages = request.Messages,
            BattleInvites = request.BattleInvites,
            OnlineStatus = request.OnlineStatus,
            LastSeen = request.LastSeen,
            UpdatedAtUtc = DateTime.UtcNow
        };

        if (!SocialRules.IsValidPrivacy(candidate))
        {
            throw new AppException(
                400, "INVALID_SOCIAL_PRIVACY");
        }

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        var users = await context.Users
            .FromSqlInterpolated($"""
                SELECT *
                FROM "Users"
                WHERE "Id" = {userId}
                FOR UPDATE
                """)
            .AsNoTracking()
            .ToListAsync(cancellationToken);

        if (users.Count != 1 ||
            !users[0].EmailVerified)
        {
            throw new AppException(
                404, "SOCIAL_USER_NOT_FOUND");
        }

        var settings = await context.SocialPrivacySettings
            .SingleOrDefaultAsync(
                x => x.UserId == userId,
                cancellationToken);

        if (settings is null)
        {
            settings = candidate;
            context.SocialPrivacySettings.Add(settings);
        }
        else
        {
            settings.FriendRequests =
                candidate.FriendRequests;

            settings.Messages =
                candidate.Messages;

            settings.BattleInvites =
                candidate.BattleInvites;

            settings.OnlineStatus =
                candidate.OnlineStatus;

            settings.LastSeen =
                candidate.LastSeen;

            settings.UpdatedAtUtc =
                candidate.UpdatedAtUtc;
        }

        await context.SaveChangesAsync(cancellationToken);

        await transaction.CommitAsync(cancellationToken);

        return ToResponse(settings);
    }

    private static SocialPrivacyDto ToResponse(
        SocialPrivacySettings settings)
    {
        return new SocialPrivacyDto(
            settings.FriendRequests,
            settings.Messages,
            settings.BattleInvites,
            settings.OnlineStatus,
            settings.LastSeen);
    }
}