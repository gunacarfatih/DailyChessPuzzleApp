using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleProfileService(
    ApplicationDbContext context,
    IOptions<BattleSettings> options)
{
    public async Task<int> GetRatingAsync(
        int userId,
        CancellationToken cancellationToken = default)
    {
        var rating = await context.BattlePlayerProfiles
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .Select(x => (int?)x.Rating)
            .SingleOrDefaultAsync(cancellationToken);

        return rating ??
            options.Value.InitialPlayerRating;
    }

    public async Task<BattleProfileDto> GetAsync(
        int userId,
        CancellationToken cancellationToken = default)
    {
        var profile = await context.BattlePlayerProfiles
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.UserId == userId,
                cancellationToken);

        profile ??= new BattlePlayerProfile
        {
            UserId = userId,
            Rating = options.Value.InitialPlayerRating,
            PeakRating = options.Value.InitialPlayerRating
        };

        var rankedMatches =
            profile.RankedWins +
            profile.RankedLosses +
            profile.RankedDraws;

        var rankedFriendlyMatches =
            profile.RankedFriendlyWins +
            profile.RankedFriendlyLosses +
            profile.RankedFriendlyDraws;

        var friendlyMatches =
            profile.FriendlyWins +
            profile.FriendlyLosses +
            profile.FriendlyDraws;

        return new BattleProfileDto(
            profile.Rating,
            profile.PeakRating,
            profile.RankedWins,
            profile.RankedLosses,
            profile.RankedDraws,
            rankedMatches,
            Percentage(
                profile.RankedWins,
                rankedMatches),
            profile.RankedFriendlyWins,
            profile.RankedFriendlyLosses,
            profile.RankedFriendlyDraws,
            rankedFriendlyMatches,
            Percentage(
                profile.RankedFriendlyWins,
                rankedFriendlyMatches),
            profile.FriendlyWins,
            profile.FriendlyLosses,
            profile.FriendlyDraws,
            friendlyMatches,
            Percentage(
                profile.FriendlyWins,
                friendlyMatches),
            profile.CurrentWinStreak,
            profile.BestWinStreak,
            profile.TotalSolvedPuzzles,
            profile.TotalSkippedPuzzles,
            profile.TotalWrongMoves,
            profile.TotalCorrectMoves,
            Percentage(
                profile.TotalCorrectMoves,
                profile.TotalCorrectMoves +
                profile.TotalWrongMoves));
    }

    private static decimal Percentage(
        long numerator,
        long denominator)
    {
        return denominator == 0
            ? 0m
            : Math.Round(
                numerator * 100m / denominator,
                2,
                MidpointRounding.AwayFromZero);
    }
}