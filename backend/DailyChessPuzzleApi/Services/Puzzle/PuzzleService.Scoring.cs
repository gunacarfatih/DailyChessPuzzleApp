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
        private static void EnsureMoveAllowed(DateTime? allowedAtUtc, DateTime receivedAtUtc)
        {
            if (allowedAtUtc.HasValue && receivedAtUtc < allowedAtUtc.Value)
                throw new AppException(409, "ANIMATION_IN_PROGRESS");
        }

        private long AddServerCompensation(long accumulated, long started)
        {
            var elapsed = (long)Stopwatch.GetElapsedTime(started).TotalMilliseconds;
            return Math.Min(_scoringSettings.MaximumServerCompensationPerSessionMilliseconds,
                accumulated + Math.Min(elapsed, _scoringSettings.MaximumServerCompensationPerRequestMilliseconds));
        }

        private static int CalculateDailySessionSeconds(
            PuzzleGameSession session)
        {
            long milliseconds = session.TotalElapsedMilliseconds ??
                Math.Max(0L,
                    ((session.CompletedAtUtc ?? DateTime.UtcNow) -
                     session.StartedAtUtc).Ticks / TimeSpan.TicksPerMillisecond);

            return (int)Math.Min(
                int.MaxValue,
                Math.Ceiling(milliseconds / 1000m));
        }

        private ScoringResult CalculateBonusScore(
            BonusPuzzleAssignment assignment, CachedPuzzle cachedPuzzle, DateTime endAtUtc, bool solved)
        {
            int requiredPlayerMoves = cachedPuzzle.Moves.Length / 2;
            if (requiredPlayerMoves <= 0)
                throw new AppException(500, "PUZZLE_MOVES_INVALID");

            long elapsed = assignment.TotalElapsedMilliseconds ?? Math.Max(0L,
                (endAtUtc - assignment.StartedAtUtc!.Value).Ticks / TimeSpan.TicksPerMillisecond);

            var result = _scoringService.Calculate(new ScoringInput
            {
                Rating = cachedPuzzle.Rating,
                RequiredPlayerMoves = requiredPlayerMoves,
                WrongMoves = assignment.WrongMoves,
                UsedHint = assignment.UsedHint,
                TotalElapsedMilliseconds = elapsed,
                CompensatedOpponentMoves = assignment.CompensatedOpponentMoves,
                ServerCompensationMilliseconds = assignment.ServerCompensationMilliseconds,
                IsCompleted = solved,
                IsBonus = true
            });

            assignment.TotalElapsedMilliseconds = result.TotalElapsedMilliseconds;
            assignment.AnimationCompensationMilliseconds = result.AnimationCompensationMilliseconds;
            assignment.AdjustedElapsedMilliseconds = result.AdjustedElapsedMilliseconds;
            return result;
        }

        private decimal CalculateDailySessionScore(PuzzleGameSession session, CachedPuzzle cachedPuzzle)
        {
            if (session.CompletedScore.HasValue) return session.CompletedScore.Value;
            var moves = cachedPuzzle.Moves;
            int requiredPlayerMoves = moves.Length / 2;
            if (requiredPlayerMoves <= 0)
                throw new AppException(500, "PUZZLE_MOVES_INVALID");

            long elapsed = session.TotalElapsedMilliseconds ?? Math.Max(0L,
                ((session.CompletedAtUtc ?? session.StartedAtUtc) -
                 session.StartedAtUtc).Ticks / TimeSpan.TicksPerMillisecond);

            var result = _scoringService.Calculate(new ScoringInput
            {
                Rating = cachedPuzzle.Rating,
                RequiredPlayerMoves = requiredPlayerMoves,
                WrongMoves = session.WrongMoves,
                UsedHint = session.UsedHint,
                TotalElapsedMilliseconds = elapsed,
                CompensatedOpponentMoves = session.CompensatedOpponentMoves,
                ServerCompensationMilliseconds = session.ServerCompensationMilliseconds,
                IsCompleted = session.IsCompleted,
                IsBonus = false
            });

            session.TotalElapsedMilliseconds ??= result.TotalElapsedMilliseconds;
            session.AnimationCompensationMilliseconds = result.AnimationCompensationMilliseconds;
            session.AdjustedElapsedMilliseconds = result.AdjustedElapsedMilliseconds;
            session.CompletedScore = result.Score;
            return result.Score;
        }

    }
}
