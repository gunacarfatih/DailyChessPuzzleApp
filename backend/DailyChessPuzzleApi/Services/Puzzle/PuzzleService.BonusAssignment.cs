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
        // BONUS ATAMA
        // ---------------------------------------------------------

        private async Task TryCreateBonusAssignmentAsync(
            int userId,
            int? mainPuzzleId,
            DateOnly today,
            CancellationToken cancellationToken)
        {
            if (userId <= 0)
                return;

            var existing = await _context.BonusPuzzleAssignments
                .AnyAsync(
                    x => x.UserId == userId &&
                         x.PuzzleDate == today,
                    cancellationToken);

            if (existing)
                return;

            var registeredDailyPuzzleId = await _context.DailyPuzzles
                .Where(x =>
                    x.PuzzleDate == today &&
                    x.Audience == PuzzleAudience.Registered)
                .Select(x => (int?)x.PuzzleId)
                .FirstOrDefaultAsync(cancellationToken);

            if (!registeredDailyPuzzleId.HasValue)
            {
                _logger.LogWarning(
                    "Registered daily puzzle not found. UserId: {UserId}, Date: {Date}",
                    userId,
                    today);

                return;
            }

            var mainAttempt = await _context.PuzzleAttempts
                .AsNoTracking()
                .Where(x =>
                    x.UserId == userId &&
                    x.PlayedOn == today &&
                    x.PuzzleId == registeredDailyPuzzleId.Value &&
                    x.WrongMoves == 0 &&
                    !x.UsedHint &&
                    !x.IsScoreDepleted &&
                    x.Score > 0m)
                .OrderByDescending(x => x.SubmittedAtUtc)
                .FirstOrDefaultAsync(cancellationToken);

            if (mainAttempt == null)
                return;

            if (mainPuzzleId.HasValue &&
                mainPuzzleId.Value != registeredDailyPuzzleId.Value)
            {
                _logger.LogWarning(
                    "Submitted puzzle does not match registered daily puzzle. UserId: {UserId}",
                    userId);

                return;
            }

            var candidates = _context.Puzzles
                .AsNoTracking()
                .Where(p =>
                    p.IsActive &&
                    p.Rating > BonusMinimumRating &&
                    p.Id != registeredDailyPuzzleId.Value &&
                    !_context.PuzzleAttempts.Any(a =>
                        a.UserId == userId &&
                        a.PuzzleId == p.Id) &&
                    !_context.PuzzleGameSessions.Any(s =>
                        s.UserId == userId &&
                        s.PuzzleId == p.Id));

            var candidateCount = await candidates.CountAsync(cancellationToken);

            if (candidateCount == 0)
            {
                _logger.LogWarning(
                    "No available bonus candidates. UserId: {UserId}",
                    userId);

                return;
            }

            var selectedId = await candidates
                .OrderBy(p => p.Id)
                .Skip(Random.Shared.Next(candidateCount))
                .Select(p => p.Id)
                .FirstAsync(cancellationToken);

            var assignment = new BonusPuzzleAssignment
            {
                UserId = userId,
                PuzzleId = selectedId,
                PuzzleDate = today,
                CurrentMoveIndex = 1,
                WrongMoves = 0,
                UsedHint = false,
                IsCompleted = false,
                CreatedAtUtc = DateTime.UtcNow
            };

            _context.BonusPuzzleAssignments.Add(assignment);

            try
            {
                await _context.SaveChangesAsync(cancellationToken);

                _logger.LogInformation(
                    "Bonus puzzle assigned. UserId: {UserId}, PuzzleId: {PuzzleId}",
                    userId,
                    selectedId);
            }
            catch (DbUpdateException ex) when (IsUniqueViolation(ex))
            {
                _context.Entry(assignment).State = EntityState.Detached;

                _logger.LogInformation(
                    "Bonus assignment already created concurrently. UserId: {UserId}",
                    userId);
            }
        }

    }
}
