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
        private static string? NormalizeClientId(string? clientId)
        {
            return string.IsNullOrWhiteSpace(clientId)
                ? null
                : clientId.Trim();
        }

        private static string? NormalizeCountryCode(string? countryCode)
        {
            return string.IsNullOrWhiteSpace(countryCode)
                ? null
                : countryCode.Trim().ToUpperInvariant();
        }

        private static bool IsUniqueViolation(DbUpdateException exception)
        {
            return exception.InnerException is PostgresException postgres &&
                   postgres.SqlState == PostgresErrorCodes.UniqueViolation;
        }

        private PuzzleSessionResponse ToSessionResponse(
            PuzzleGameSession session,
            CachedPuzzle cachedPuzzle,
            string? hintSquare = null,
            decimal? score = null)
        {
            var moves = cachedPuzzle.Moves;

            var playedMoveCount = Math.Clamp(
                session.CurrentMoveIndex,
                0,
                moves.Length);

            return new PuzzleSessionResponse
            {
                SessionId = session.Id,
                PuzzleId = session.PuzzleId,
                Fen = cachedPuzzle.Fen,
                PlayedMoves = moves.Take(playedMoveCount).ToList(),
                CurrentMoveIndex = session.CurrentMoveIndex,
                WrongMoves = session.WrongMoves,
                UsedHint = session.UsedHint,
                IsSolved = session.IsCompleted,
                IsCompleted = session.IsCompleted,
                StartedAtUtc = session.StartedAtUtc,
                HintSquare = hintSquare,
                Score = score
            };
        }

        private PuzzleSessionResponse ToBonusSessionResponse(
            BonusPuzzleAssignment assignment,
            CachedPuzzle cachedPuzzle,
            string? hintSquare = null)
        {
            var moves = cachedPuzzle.Moves;

            var playedMoveCount = Math.Clamp(
                assignment.CurrentMoveIndex,
                0,
                moves.Length);

            return new PuzzleSessionResponse
            {
                PuzzleId = assignment.PuzzleId,
                PlayedMoves = moves.Take(playedMoveCount).ToList(),
                CurrentMoveIndex = assignment.CurrentMoveIndex,
                WrongMoves = assignment.WrongMoves,
                UsedHint = assignment.UsedHint,
                IsSolved = assignment.CompletedAtUtc.HasValue,
                IsCompleted = assignment.IsCompleted,
                StartedAtUtc = assignment.StartedAtUtc ?? DateTime.UtcNow,
                HintSquare = hintSquare,
                RemainingSeconds = GetBonusRemainingSeconds(assignment),
                Score = assignment.PuzzleAttempt?.Score
            };
        }

        private static string GetDifficulty(int rating) => PuzzleDifficulty.NameFor(rating);
    }
}
