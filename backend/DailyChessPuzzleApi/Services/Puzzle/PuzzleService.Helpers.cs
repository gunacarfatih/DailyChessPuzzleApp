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

        private static string? GetActiveHintMove(
            CachedPuzzle puzzle,
            int currentMoveIndex,
            int? lastHintMoveIndex,
            bool isClosed)
        {
            if (isClosed ||
                lastHintMoveIndex != currentMoveIndex ||
                currentMoveIndex < 0 ||
                currentMoveIndex >= puzzle.Moves.Length)
            {
                return null;
            }

            var move = puzzle.Moves[currentMoveIndex];

            return move.Length >= 4 ? move : null;
        }

        private PuzzleSessionResponse ToSessionResponse(
            PuzzleGameSession session,
            CachedPuzzle cachedPuzzle,
            string? hintSquare = null,
            decimal? score = null)
        {
            var moves = cachedPuzzle.Moves;

            var hintMove = GetActiveHintMove(
                cachedPuzzle,
                session.CurrentMoveIndex,
                session.LastHintMoveIndex,
                session.IsCompleted ||
                session.IsScoreDepleted ||
                session.CompletedAtUtc.HasValue);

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
                HintCount = Math.Max(session.HintCount, session.UsedHint ? 1 : 0),
                IsScoreDepleted = session.IsScoreDepleted,
                CanUseHint = !session.IsCompleted &&
                    !session.IsScoreDepleted &&
                    !session.CompletedAtUtc.HasValue &&
                    session.CurrentMoveIndex < moves.Length &&
                    session.LastHintMoveIndex != session.CurrentMoveIndex,
                HintFromSquare = hintMove?[..2],
                HintToSquare = hintMove?.Substring(2, 2),
                IsSolved = session.IsCompleted && !session.IsScoreDepleted && session.CompletedAtUtc.HasValue,
                IsCompleted = session.IsCompleted,
                StartedAtUtc = session.StartedAtUtc,
                HintSquare = hintMove?[..2],
                Score = session.IsScoreDepleted ? 0m : score
            };
        }

        private PuzzleSessionResponse ToBonusSessionResponse(
            BonusPuzzleAssignment assignment,
            CachedPuzzle cachedPuzzle,
            string? hintSquare = null)
        {
            var moves = cachedPuzzle.Moves;

            var hintMove = GetActiveHintMove(
                cachedPuzzle,
                assignment.CurrentMoveIndex,
                assignment.LastHintMoveIndex,
                assignment.IsCompleted ||
                assignment.IsScoreDepleted ||
                assignment.CompletedAtUtc.HasValue);

            var playedMoveCount = Math.Clamp(
                assignment.CurrentMoveIndex,
                0,
                moves.Length);

            return new PuzzleSessionResponse
            {
                PuzzleId = assignment.PuzzleId,
                Fen = cachedPuzzle.Fen,
                PlayedMoves = moves.Take(playedMoveCount).ToList(),
                CurrentMoveIndex = assignment.CurrentMoveIndex,
                WrongMoves = assignment.WrongMoves,
                UsedHint = assignment.UsedHint,
                HintCount = Math.Max(assignment.HintCount, assignment.UsedHint ? 1 : 0),
                IsScoreDepleted = assignment.IsScoreDepleted,
                CanUseHint = !assignment.IsCompleted &&
                    !assignment.IsScoreDepleted &&
                    !assignment.CompletedAtUtc.HasValue &&
                    assignment.CurrentMoveIndex < moves.Length &&
                    assignment.LastHintMoveIndex != assignment.CurrentMoveIndex,
                HintFromSquare = hintMove?[..2],
                HintToSquare = hintMove?.Substring(2, 2),
                IsSolved = assignment.CompletedAtUtc.HasValue && !assignment.IsScoreDepleted,
                IsCompleted = assignment.IsCompleted,
                StartedAtUtc = assignment.StartedAtUtc ?? DateTime.UtcNow,
                HintSquare = hintMove?[..2],
                RemainingSeconds = GetBonusRemainingSeconds(assignment),
                Score = assignment.IsScoreDepleted ? 0m : assignment.PuzzleAttempt?.Score
            };
        }

        private static string GetDifficulty(int rating) => PuzzleDifficulty.NameFor(rating);
    }
}
