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
        // SATIR KİLİDİ YARDIMCILARI
        // ---------------------------------------------------------

        private async Task EnsureLockedUserAsync(int? userId, CancellationToken cancellationToken)
        {
            if (!userId.HasValue)
                return;

            var user = await _context.Users
                .FromSqlInterpolated($"""
                    SELECT * FROM "Users" WHERE "Id" = {userId.Value} FOR UPDATE
                    """)
                .AsNoTracking()
                .FirstOrDefaultAsync(cancellationToken);

            if (user == null)
                throw new AppException(401, "INVALID_ACCESS_TOKEN");
        }

        private Task<PuzzleGameSession?> FindActiveDailySessionAsync(
            int? userId,
            string? clientId,
            DateOnly puzzleDate,
            CancellationToken cancellationToken)
        {
            var query = _context.PuzzleGameSessions
                .Where(x => !x.IsCompleted && x.PuzzleDate == puzzleDate);

            query = userId.HasValue
                ? query.Where(x => x.UserId == userId.Value)
                : query.Where(x => x.UserId == null && x.ClientId == clientId);

            return query.OrderByDescending(x => x.Id)
                .FirstOrDefaultAsync(cancellationToken);
        }

        private async Task<PuzzleGameSession?> GetLockedDailySessionAsync(
            int sessionId,
            int? userId,
            string? clientId,
            CancellationToken cancellationToken)
        {
            await EnsureLockedUserAsync(userId, cancellationToken);
            PuzzleGameSession? session;

            if (userId.HasValue)
            {
                session = await _context.PuzzleGameSessions
                    .FromSqlInterpolated(
                        $"""
                        SELECT *
                        FROM "PuzzleGameSessions"
                        WHERE "Id" = {sessionId}
                          AND "UserId" = {userId.Value}
                        FOR UPDATE
                        """)
                    .FirstOrDefaultAsync(cancellationToken);
            }
            else
            {
                session = await _context.PuzzleGameSessions
                    .FromSqlInterpolated(
                        $"""
                        SELECT *
                        FROM "PuzzleGameSessions"
                        WHERE "Id" = {sessionId}
                          AND "UserId" IS NULL
                          AND "ClientId" = {clientId}
                        FOR UPDATE
                        """)
                    .FirstOrDefaultAsync(cancellationToken);
            }

            if (session == null)
                return null;

            return session;
        }

        private async Task<BonusPuzzleAssignment?> GetLockedBonusAssignmentAsync(
            int userId,
            DateOnly today,
            CancellationToken cancellationToken)
        {
            await EnsureLockedUserAsync(userId, cancellationToken);
            var assignment = await _context.BonusPuzzleAssignments
                .FromSqlInterpolated(
                    $"""
                    SELECT *
                    FROM "BonusPuzzleAssignments"
                    WHERE "UserId" = {userId}
                      AND "PuzzleDate" = {today}
                    FOR UPDATE
                    """)
                .FirstOrDefaultAsync(cancellationToken);

            if (assignment != null)
            {
                await _context.Entry(assignment)
                    .Reference(x => x.PuzzleAttempt)
                    .LoadAsync(cancellationToken);
            }

            return assignment;
        }

    }
}
