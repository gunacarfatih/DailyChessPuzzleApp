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
        // GÜNÜN BULMACASI
        // ---------------------------------------------------------

        public async Task<PuzzleTodayResponse?> GetTodayAsync(
        int? userId,
        string? clientId,
        CancellationToken cancellationToken = default)
        {
            var today = DateOnly.FromDateTime(DateTime.UtcNow);

            clientId = NormalizeClientId(clientId);

            if (!userId.HasValue && clientId == null)
                throw new ArgumentException("CLIENT_ID_REQUIRED");

            var puzzle = await GetDailyPuzzleAsync(userId, today, cancellationToken);

            if (puzzle == null)
            {
                _logger.LogWarning(
                    "No active puzzle found. Date: {Date}, Audience: {Audience}",
                    today,
                    userId.HasValue ? PuzzleAudience.Registered : PuzzleAudience.Guest);

                return null;
            }

            var attemptsQuery = _context.PuzzleAttempts
                .AsNoTracking()
                .Where(a =>
                    a.PuzzleId == puzzle.Id &&
                    a.PlayedOn == today);

            if (userId.HasValue)
            {
                attemptsQuery = attemptsQuery.Where(
                    a => a.UserId == userId.Value);
            }
            else
            {
                attemptsQuery = attemptsQuery.Where(
                    a => a.UserId == null &&
                         a.ClientId == clientId);
            }

            var previousAttempt = await attemptsQuery
                .FirstOrDefaultAsync(cancellationToken);

            return new PuzzleTodayResponse
            {
                Id = puzzle.Id,
                Difficulty = GetDifficulty(puzzle.Rating),
                IsSolved = previousAttempt != null &&
                           !previousAttempt.IsScoreDepleted &&
                           previousAttempt.Score > 0m,
                IsScoreDepleted = previousAttempt?.IsScoreDepleted ?? false,
                HasRecordedAttempt = previousAttempt != null,
                PreviousScore = previousAttempt?.Score,
                ResettableSessionId = !userId.HasValue || previousAttempt != null
                    ? (await FindActiveDailySessionAsync(userId, clientId, today, cancellationToken))?.Id
                    : null
            };
        }

        // ---------------------------------------------------------
        // GÜNLÜK BULMACA OTURUMU
        // Aktif oturum varsa Redis ilerlemesiyle devam eder.
        // ---------------------------------------------------------

        public async Task<PuzzleSessionResponse> StartSessionAsync(
            int? userId,
            string? clientId,
            CancellationToken cancellationToken = default,
            bool requireCleanPractice = false)
        {
            var today = DateOnly.FromDateTime(DateTime.UtcNow);

            clientId = NormalizeClientId(clientId);

            if (!userId.HasValue && clientId == null)
                throw new ArgumentException("CLIENT_ID_REQUIRED");

            var puzzle = await GetDailyPuzzleAsync(
                userId,
                today,
                cancellationToken);

            if (puzzle == null)
                throw new KeyNotFoundException("Today's puzzle was not found.");

            var cachedPuzzle = await GetCachedPuzzleAsync(puzzle.Id, cancellationToken);
            var moves = cachedPuzzle.Moves;

            if (moves.Length < 2)
                throw new AppException(500, "PUZZLE_MOVES_INVALID");

            await using var transaction = await _context.Database.BeginTransactionAsync(cancellationToken);
            await EnsureLockedUserAsync(userId, cancellationToken);

            var existingSession = await FindActiveDailySessionAsync(
                userId,
                clientId,
                today,
                cancellationToken);
            if (existingSession != null)
            {
                var active = await _sessions.GetAsync(GameSessionType.Daily, existingSession.Id);
                if (active != null)
                {
                    if (requireCleanPractice && (!userId.HasValue || await HasDailyAttemptAsync(userId.Value, existingSession, cancellationToken)))
                        throw new AppException(409, "SESSION_VERSION_CONFLICT");
                    await transaction.CommitAsync(cancellationToken);
                    return await GetSessionStatusAsync(
                        active.Id, userId, clientId, cancellationToken);
                }

                // Mutable progress exists only in Redis. Never grant a fresh scored attempt after loss.
                if (userId.HasValue && !await HasDailyAttemptAsync(userId.Value, existingSession, cancellationToken))
                    throw new AppException(503, "GAME_SESSION_UNAVAILABLE");

                existingSession.IsCompleted = true;
                await _context.SaveChangesAsync(cancellationToken);
            }

            string? countryCode = null;

            if (userId.HasValue)
            {
                countryCode = await _context.Users
                    .AsNoTracking()
                    .Where(x => x.Id == userId.Value)
                    .Select(x => x.CountryCode)
                    .FirstOrDefaultAsync(cancellationToken);

                countryCode = NormalizeCountryCode(countryCode);
            }

            var now = DateTime.UtcNow;

            var session = new PuzzleGameSession
            {
                PuzzleId = puzzle.Id,
                UserId = userId,
                ClientId = userId.HasValue ? null : clientId,
                CountryCode = countryCode,
                PuzzleDate = today,
                CurrentMoveIndex = 1,
                WrongMoves = 0,
                UsedHint = false,
                StartedAtUtc = now,
                CreatedAtUtc = now,
                IsCompleted = false
            };

            _context.PuzzleGameSessions.Add(session);

            try
            {
                await _context.SaveChangesAsync(cancellationToken);
            }
            catch (DbUpdateException exception) when (IsUniqueViolation(exception))
            {
                _context.Entry(session).State = EntityState.Detached;
                var concurrentSession = await FindActiveDailySessionAsync(
                    userId,
                    clientId,
                    today,
                    cancellationToken);
                if (concurrentSession != null)
                {
                    var concurrent = await _sessions.GetAsync(GameSessionType.Daily, concurrentSession.Id)
                        ?? throw new AppException(409, "SESSION_NOT_FOUND");
                    if (requireCleanPractice && (!userId.HasValue || await HasDailyAttemptAsync(userId.Value, concurrentSession, cancellationToken)))
                        throw new AppException(409, "SESSION_VERSION_CONFLICT");
                    await transaction.CommitAsync(cancellationToken);
                    return await GetSessionStatusAsync(
                        concurrent.Id, userId, clientId, cancellationToken);
                }
                throw;
            }

            var game = new GameSession
            {
                Id = session.Id,
                Type = GameSessionType.Daily,
                PuzzleId = session.PuzzleId,
                UserId = session.UserId,
                ClientId = session.ClientId,
                CountryCode = session.CountryCode,
                PuzzleDate = session.PuzzleDate,
                StartedAtUtc = session.StartedAtUtc,
                CreatedAtUtc = session.CreatedAtUtc
            };
            if (!await _sessions.CreateAsync(game))
                throw new AppException(409, "SESSION_CONFLICT");

            await transaction.CommitAsync(cancellationToken);
            return ToGameResponse(game, cachedPuzzle);
        }

        // ---------------------------------------------------------
        // GÜNLÜK BULMACA HAMLESİ
        // ---------------------------------------------------------

        public Task<PuzzleSessionResponse> SubmitMoveAsync(
            PuzzleMoveRequest request,
            int? userId,
            CancellationToken cancellationToken = default)
        {
            if (request.SessionId is not > 0)
                throw new ArgumentException("SESSION_ID_REQUIRED");
            if (string.IsNullOrWhiteSpace(request.Uci))
                throw new ArgumentException("INVALID_MOVE");

            return PlayAsync(GameSessionType.Daily, request.SessionId.Value, userId,
                request.ClientId, MakeMove(request), cancellationToken);
        }

        public Task<PuzzleSessionResponse> UseHintAsync(
            int sessionId,
            int? userId,
            string? clientId,
            CancellationToken cancellationToken = default,
            Guid? operationId = null,
            int? expectedMoveIndex = null)
        {
            if (sessionId <= 0)
                throw new ArgumentException("SESSION_ID_REQUIRED");

            return PlayAsync(GameSessionType.Daily, sessionId, userId, clientId,
                MakeHint(operationId, expectedMoveIndex), cancellationToken);
        }

    }
}
