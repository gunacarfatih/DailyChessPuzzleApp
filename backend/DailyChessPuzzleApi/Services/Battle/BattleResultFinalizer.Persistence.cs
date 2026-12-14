using DailyChessPuzzleApi.Models.Battle;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed partial class BattleResultFinalizer
{
    private async Task<BattlePlayerProfile?> GetProfileAsync(
        int userId,
        bool userExists,
        bool createIfMissing,
        DateTime nowUtc,
        CancellationToken cancellationToken)
    {
        if (!userExists)
            return null;

        var profile = await context.BattlePlayerProfiles
            .SingleOrDefaultAsync(
                x => x.UserId == userId,
                cancellationToken);

        if (profile is not null)
            return profile;

        if (!createIfMissing)
            return null;

        profile = new BattlePlayerProfile
        {
            UserId = userId,
            Rating = options.Value.InitialPlayerRating,
            PeakRating = options.Value.InitialPlayerRating,
            CreatedAtUtc = nowUtc,
            UpdatedAtUtc = nowUtc
        };

        context.BattlePlayerProfiles.Add(profile);

        return profile;
    }

    private async Task UpsertMatchAsync(
        BattleSession session,
        HashSet<int> existingIds,
        CancellationToken cancellationToken)
    {
        var match = await context.BattleMatches
            .SingleOrDefaultAsync(
                x => x.Id == session.Id,
                cancellationToken);

        if (match is null)
        {
            match = new BattleMatch
            {
                Id = session.Id,
                Type = session.Type,
                DurationSeconds = session.DurationSeconds,
                CreatedAtUtc = session.CreatedAtUtc,
                RematchOfId = session.RematchOfId
            };

            context.BattleMatches.Add(match);
        }

        match.PlayerAId = existingIds.Contains(
            session.PlayerA.UserId)
            ? session.PlayerA.UserId
            : null;

        match.PlayerBId = existingIds.Contains(
            session.PlayerB.UserId)
            ? session.PlayerB.UserId
            : null;

        match.WinnerUserId =
            session.WinnerUserId.HasValue &&
            existingIds.Contains(
                session.WinnerUserId.Value)
            ? session.WinnerUserId
            : null;

        match.RatingDay = session.RatingDay;

        match.IsRatingApplied =
            session.Status == BattleMatchStatus.Completed &&
            BattleMatchTypeRules.IsRated(session.Type);

        match.Status = session.Status;
        match.StartedAtUtc = session.StartedAtUtc;
        match.CompletedAtUtc = session.CompletedAtUtc;
        match.CompletionReason = session.CompletionReason;
        match.Version = session.Version;
    }
}