using System.Collections.Immutable;
using System.Diagnostics;
using System.Globalization;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Options;
using Npgsql;

namespace DailyChessPuzzleApi.Services
{
    public partial class PuzzleService
    {
        // ---------------------------------------------------------
        // YARDIMCI METOTLAR
        // ---------------------------------------------------------

        private async Task<DailyPuzzleSummary?> GetDailyPuzzleAsync(
            int? userId,
            DateOnly today,
            CancellationToken cancellationToken)
        {
            var audience = userId.HasValue
                ? PuzzleAudience.Registered
                : PuzzleAudience.Guest;

            var key = (typeof(DailyPuzzleSummary), today, audience);
            if (_memoryCache.TryGetValue<DailyPuzzleSummary>(key, out var puzzle))
                return puzzle;

            // Assignment fills both audiences, so serialize cold loads across both.
            await DailyPuzzleLoadGate.WaitAsync(cancellationToken);
            try
            {
                if (_memoryCache.TryGetValue<DailyPuzzleSummary>(key, out puzzle))
                    return puzzle;

                var query = _context.DailyPuzzles.AsNoTracking()
                    .Where(x => x.PuzzleDate == today && x.Audience == audience && x.Puzzle.IsActive)
                    .Select(x => new DailyPuzzleSummary(x.PuzzleId, x.Puzzle.Rating));
                puzzle = await query.FirstOrDefaultAsync(cancellationToken);
                if (puzzle == null)
                {
                    await _dailyPuzzleService.AssignDailyPuzzleAsync(today, cancellationToken);
                    puzzle = await query.FirstOrDefaultAsync(cancellationToken);
                }

                if (puzzle != null)
                {
                    _memoryCache.Set(key, puzzle, new MemoryCacheEntryOptions
                    {
                        AbsoluteExpiration = today.AddDays(1).ToDateTime(TimeOnly.MinValue, DateTimeKind.Utc),
                        Size = 1
                    });
                }

                return puzzle;
            }
            finally
            {
                DailyPuzzleLoadGate.Release();
            }
        }

        private sealed record DailyPuzzleSummary(int Id, int Rating);

        private async Task<CachedPuzzle> GetCachedPuzzleAsync(
            int puzzleId, CancellationToken cancellationToken)
        {
            if (_puzzleCacheService != null)
            {
                return await _puzzleCacheService.GetAsync(puzzleId, cancellationToken)
                    ?? throw new KeyNotFoundException("PUZZLE_NOT_FOUND");
            }

            // Compatibility for callers constructing the service directly.
            var puzzle = await _context.Puzzles.AsNoTracking()
                .Where(x => x.Id == puzzleId)
                .Select(x => new { x.Id, x.Fen, x.Moves, x.Rating, x.IsActive })
                .SingleOrDefaultAsync(cancellationToken)
                ?? throw new KeyNotFoundException("PUZZLE_NOT_FOUND");

            return new CachedPuzzle(puzzle.Id, puzzle.Fen,
                puzzle.Moves.Split(' ', StringSplitOptions.RemoveEmptyEntries |
                    StringSplitOptions.TrimEntries).ToImmutableArray(),
                puzzle.Rating, puzzle.IsActive);
        }

    }
}
