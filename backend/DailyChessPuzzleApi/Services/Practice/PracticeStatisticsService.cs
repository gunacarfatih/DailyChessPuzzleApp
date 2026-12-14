using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Practice;
using DailyChessPuzzleApi.Models.Practice;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Practice;

public sealed class PracticeStatisticsService(
    ApplicationDbContext context)
{
    public async Task<PracticeStatsResponse> GetAsync(
        int userId,
        CancellationToken cancellationToken = default)
    {
        var result = await context.PracticeAttempts
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .GroupBy(x => x.UserId)
            .Select(g => new
            {
                Total = g.Count(),

                Solved = g.Count(x =>
                    x.Outcome ==
                        PracticePuzzleOutcome.Solved),

                Perfect = g.Count(x =>
                    x.Outcome ==
                        PracticePuzzleOutcome.Solved &&
                    x.WrongMoves == 0 &&
                    x.HintCount == 0),

                Skipped = g.Count(x =>
                    x.Outcome ==
                        PracticePuzzleOutcome.Skipped),

                Revealed = g.Count(x =>
                    x.Outcome ==
                        PracticePuzzleOutcome.SolutionRevealed),

                Correct = g.Sum(x => (long)x.CorrectMoves),
                Wrong = g.Sum(x => (long)x.WrongMoves),
                Hints = g.Sum(x => (long)x.HintCount),

                AverageSolveMilliseconds = g
                    .Where(x =>
                        x.Outcome ==
                            PracticePuzzleOutcome.Solved)
                    .Average(x =>
                        (double?)x.DurationMilliseconds),

                TotalMilliseconds =
                    g.Sum(x => x.DurationMilliseconds)
            })
            .SingleOrDefaultAsync(cancellationToken);

        if (result is null)
        {
            return new(
                0, 0, 0, 0, 0, 0,
                0, 0, 0, 0, 0, 0);
        }

        var moves = result.Correct + result.Wrong;

        return new PracticeStatsResponse(
            result.Total,
            result.Solved,
            result.Perfect,
            result.Skipped,
            result.Revealed,
            result.Correct,
            result.Wrong,
            result.Hints,
            moves == 0
                ? 0
                : Math.Round(
                    100.0 * result.Correct / moves, 2),
            Math.Round(
                100.0 * result.Solved / result.Total, 2),
            Math.Round(
                (result.AverageSolveMilliseconds ?? 0)
                    / 1000.0, 2),
            Math.Round(
                result.TotalMilliseconds / 1000.0, 2));
    }
}