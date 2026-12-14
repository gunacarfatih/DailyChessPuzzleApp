using DailyChessPuzzleApi.DTOs.Practice;

namespace DailyChessPuzzleApi.Services.Practice;

public sealed class PracticeThemeInsightsService(
    PracticeThemeStatisticsService statistics)
{
    public const int MinimumAttempts = 10;

    public const int MaximumThemesPerGroup = 5;

    public async Task<PracticeThemeInsightsResponse> GetAsync(
        int userId,
        CancellationToken cancellationToken = default)
    {
        var all = await statistics.GetAsync(
            userId, cancellationToken);

        var eligible = all
            .Where(x => x.Attempts >= MinimumAttempts)
            .ToArray();

        if (eligible.Length < 2)
        {
            return new PracticeThemeInsightsResponse(
                MinimumAttempts,
                eligible.Length,
                false,
                [],
                []);
        }

        var ordered = eligible
            .OrderByDescending(x => x.SolveRate)
            .ThenByDescending(x => x.Accuracy)
            .ThenByDescending(x => x.Attempts)
            .ThenBy(x => x.Theme, StringComparer.Ordinal)
            .ToArray();

        var groupSize = Math.Min(
            MaximumThemesPerGroup,
            ordered.Length / 2);

        var strongest = ordered
            .Take(groupSize)
            .ToArray();

        var weakest = ordered
            .Reverse()
            .Take(groupSize)
            .ToArray();

        return new PracticeThemeInsightsResponse(
            MinimumAttempts,
            eligible.Length,
            true,
            strongest,
            weakest);
    }
}