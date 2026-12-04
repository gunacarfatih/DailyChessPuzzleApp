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
    public partial class PuzzleService : IPuzzleService
    {
        private int BonusDurationSeconds => _scoringSettings.BonusTimeLimitSeconds;
        private const int BonusMinimumRating = 2500;
        private static readonly SemaphoreSlim DailyPuzzleLoadGate = new(1, 1);

        private readonly ApplicationDbContext _context;
        private readonly ILogger<PuzzleService> _logger;
        private readonly IDailyPuzzleService _dailyPuzzleService;
        private readonly LeaderboardOutboxSignal? _outboxSignal;
        private readonly ScoringSettings _scoringSettings;
        private readonly IScoringService _scoringService;
        private readonly IPuzzleCacheService? _puzzleCacheService;
        private readonly PuzzleMoveValidator _moveValidator;
        private readonly IMemoryCache _memoryCache;
        private readonly IGameSessionStore _sessions;
        public PuzzleService(
            ApplicationDbContext context,
            ILogger<PuzzleService> logger,
            IDailyPuzzleService dailyPuzzleService,
            IMemoryCache memoryCache,
            IGameSessionStore sessions,
            LeaderboardOutboxSignal? outboxSignal = null,
            IOptions<ScoringSettings>? scoringOptions = null,
            IScoringService? scoringService = null,
            IPuzzleCacheService? puzzleCacheService = null,
            PuzzleMoveValidator? moveValidator = null)
        {
            _context = context;
            _sessions = sessions;
            _puzzleCacheService = puzzleCacheService;
            _moveValidator = moveValidator ?? new PuzzleMoveValidator();
            _logger = logger;
            _dailyPuzzleService = dailyPuzzleService;
            _outboxSignal = outboxSignal;
            _scoringSettings = scoringOptions?.Value ?? new ScoringSettings();
            _scoringService = scoringService ?? new ScoringService(Options.Create(_scoringSettings));
            _memoryCache = memoryCache;
        }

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
                IsSolved = previousAttempt != null,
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
                    var content = await GetCachedPuzzleAsync(active.PuzzleId, cancellationToken);
                    return ToGameResponse(active, content);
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
                    return ToGameResponse(concurrent,
                        await GetCachedPuzzleAsync(concurrent.PuzzleId, cancellationToken));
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
            Guid? operationId = null)
        {
            if (sessionId <= 0)
                throw new ArgumentException("SESSION_ID_REQUIRED");

            return PlayAsync(GameSessionType.Daily, sessionId, userId, clientId,
                MakeHint(operationId), cancellationToken);
        }

        public async Task<BonusPuzzleResponse> GetBonusAsync(
            int userId,
            CancellationToken cancellationToken = default)
        {
            var today = DateOnly.FromDateTime(DateTime.UtcNow);

            var assignment = await _context.BonusPuzzleAssignments
                .Include(x => x.PuzzleAttempt)
                .FirstOrDefaultAsync(
                    x => x.UserId == userId &&
                         x.PuzzleDate == today,
                    cancellationToken);

            if (assignment == null)
            {
                return new BonusPuzzleResponse
                {
                    IsEligible = false
                };
            }

            return await ReadBonusAsync(assignment,
                await GetCachedPuzzleAsync(assignment.PuzzleId, cancellationToken));
        }

        public async Task<BonusPuzzleResponse> StartBonusAsync(
            int userId,
            CancellationToken cancellationToken = default)
        {
            var today = DateOnly.FromDateTime(DateTime.UtcNow);

            await using var transaction =
                await _context.Database.BeginTransactionAsync(
                    cancellationToken);

            try
            {
                await EnsureLockedUserAsync(userId, cancellationToken);
                await TryCreateBonusAssignmentAsync(userId, null, today, cancellationToken);

                var assignment = await GetLockedBonusAssignmentAsync(
                    userId,
                    today,
                    cancellationToken);

                if (assignment == null)
                {
                    await transaction.CommitAsync(cancellationToken);

                    return new BonusPuzzleResponse
                    {
                        IsEligible = false
                    };
                }

                var cachedPuzzle = await GetCachedPuzzleAsync(assignment.PuzzleId, cancellationToken);

                if (!assignment.StartedAtUtc.HasValue &&
                    !assignment.IsCompleted)
                {
                    var user = await _context.Users
                        .AsNoTracking()
                        .Where(x => x.Id == userId)
                        .Select(x => new { x.CountryCode })
                        .FirstOrDefaultAsync(cancellationToken);

                    if (user == null)
                        throw new UnauthorizedAccessException("USER_NOT_FOUND");

                    var game = await _sessions.GetAsync(GameSessionType.Bonus, assignment.Id);
                    if (game == null)
                    {
                        var now = DateTime.UtcNow;
                        game = new GameSession
                        {
                            Id = assignment.Id,
                            Type = GameSessionType.Bonus,
                            UserId = userId,
                            PuzzleId = assignment.PuzzleId,
                            PuzzleDate = assignment.PuzzleDate,
                            CountryCode = NormalizeCountryCode(user.CountryCode),
                            CreatedAtUtc = assignment.CreatedAtUtc,
                            StartedAtUtc = now,
                            DeadlineUtc = now.AddSeconds(BonusDurationSeconds)
                        };
                        if (!await _sessions.CreateAsync(game))
                            throw new AppException(409, "SESSION_CONFLICT");
                    }

                    if (game.UserId != userId || game.PuzzleId != assignment.PuzzleId ||
                        game.PuzzleDate != assignment.PuzzleDate)
                        throw new AppException(409, "SESSION_CONFLICT");

                    assignment.StartedAtUtc = game.StartedAtUtc;
                    assignment.CountryCode = game.CountryCode;
                    await _context.SaveChangesAsync(cancellationToken);
                }

                await transaction.CommitAsync(cancellationToken);
                return await ReadBonusAsync(assignment, cachedPuzzle);
            }
            catch
            {
                if (_context.Database.CurrentTransaction != null)
                    await transaction.RollbackAsync(cancellationToken);
                throw;
            }
        }

        public async Task<PuzzleSessionResponse> SubmitBonusMoveAsync(
            PuzzleMoveRequest request,
            int userId,
            CancellationToken cancellationToken = default)
        {
            if (string.IsNullOrWhiteSpace(request.Uci))
                throw new ArgumentException("INVALID_MOVE");

            var game = await FindBonusGameAsync(userId, cancellationToken);
            return await PlayAsync(GameSessionType.Bonus, game.Id, userId, null,
                MakeMove(request), cancellationToken, firstSnapshot: game);
        }

        public async Task<PuzzleSessionResponse> UseBonusHintAsync(
            int userId,
            CancellationToken cancellationToken = default,
            Guid? operationId = null)
        {
            var game = await FindBonusGameAsync(userId, cancellationToken);
            return await PlayAsync(GameSessionType.Bonus, game.Id, userId, null,
                MakeHint(operationId), cancellationToken, firstSnapshot: game);
        }

        public async Task<BonusPuzzleSubmitResponse> SubmitBonusAsync(
            int userId,
            CancellationToken cancellationToken = default)
        {
            var today = DateOnly.FromDateTime(DateTime.UtcNow);
            var game = await FindBonusGameOrNullAsync(userId, cancellationToken);
            if (game is null)
                return await PersistBonusAsync(userId, today, null, cancellationToken);

            for (var retry = 0; game.Status == GameSessionStatus.Active && retry < 8; retry++)
            {
                if (DateTime.UtcNow < game.DeadlineUtc)
                    throw new AppException(409, "BONUS_NOT_SOLVED");

                if (await ExpireBonusAsync(game))
                    break;

                game = await _sessions.GetAsync(GameSessionType.Bonus, game.Id)
                    ?? throw new AppException(409, "SESSION_NOT_FOUND");
            }

            if (game.Status == GameSessionStatus.Active)
                throw new AppException(409, "SESSION_VERSION_CONFLICT");

            return await PersistBonusGameAsync(game, cancellationToken);
        }

        private async Task<BonusPuzzleSubmitResponse> PersistBonusAsync(
            int userId,
            DateOnly today,
            GameSession? game,
            CancellationToken cancellationToken)
        {
            await using var transaction =
                await _context.Database.BeginTransactionAsync(
                    cancellationToken);

            try
            {
                var assignment = await GetLockedBonusAssignmentAsync(
                    userId,
                    today,
                    cancellationToken);

                if (assignment == null)
                    throw new KeyNotFoundException("BONUS_NOT_FOUND");

                if (game != null && (assignment.Id != game.Id ||
                    assignment.PuzzleId != game.PuzzleId || assignment.PuzzleDate != game.PuzzleDate))
                    throw new AppException(409, "SESSION_CONFLICT");

                var cachedPuzzle = await GetCachedPuzzleAsync(assignment.PuzzleId, cancellationToken);

                if (assignment.PuzzleAttemptId.HasValue &&
                    assignment.PuzzleAttempt == null)
                {
                    throw new AppException(
                        500,
                        "BONUS_ATTEMPT_NOT_FOUND");
                }

                if (assignment.PuzzleAttempt != null)
                {
                    await transaction.CommitAsync(cancellationToken);

                    return new BonusPuzzleSubmitResponse
                    {
                        Score = assignment.PuzzleAttempt.Score,
                        Seconds = assignment.PuzzleAttempt.Seconds,
                        IsCompleted = true,
                        Message = "Bonus sonucu daha önce kaydedilmiş."
                    };
                }

                if (assignment.IsCompleted)
                {
                    await transaction.CommitAsync(cancellationToken);

                    return new BonusPuzzleSubmitResponse
                    {
                        Score = 0,
                        Seconds = BonusDurationSeconds,
                        IsCompleted = true,
                        Message = "Bonus süresi doldu."
                    };
                }

                if (!assignment.StartedAtUtc.HasValue)
                    throw new AppException(409, "BONUS_NOT_STARTED");

                if (game == null)
                    throw new AppException(409, "SESSION_NOT_FOUND");

                ApplyBonusProgress(assignment, game);

                var now = DateTime.UtcNow;

                if (!assignment.CompletedAtUtc.HasValue)
                {
                    if (!IsBonusTimeExpired(assignment, now))
                        throw new AppException(409, "BONUS_NOT_SOLVED");

                    CalculateBonusScore(assignment, cachedPuzzle, now, false);
                    assignment.IsCompleted = true;

                    await _context.SaveChangesAsync(cancellationToken);
                    await transaction.CommitAsync(cancellationToken);

                    return new BonusPuzzleSubmitResponse
                    {
                        Score = 0,
                        Seconds = BonusDurationSeconds,
                        IsCompleted = true,
                        Message = "Bonus süresi doldu."
                    };
                }

                var result = CalculateBonusScore(assignment, cachedPuzzle, assignment.CompletedAtUtc.Value, true);

                if (!result.IsSuccessful)
                {
                    assignment.IsCompleted = true;
                    await _context.SaveChangesAsync(cancellationToken);
                    await transaction.CommitAsync(cancellationToken);

                    return new BonusPuzzleSubmitResponse
                    {
                        Score = 0m,
                        Seconds = BonusDurationSeconds,
                        IsCompleted = true,
                        Message = "Bonus süresi doldu."
                    };
                }

                var seconds = (int)Math.Min(BonusDurationSeconds,
                    Math.Ceiling(result.TotalElapsedMilliseconds / 1000m));
                decimal score = result.Score;

                var userExists = await _context.Users
                    .AnyAsync(
                        x => x.Id == userId,
                        cancellationToken);

                if (!userExists)
                    throw new UnauthorizedAccessException("USER_NOT_FOUND");

                var countryCode = assignment.CountryCode;

                var attempt = new PuzzleAttempt
                {
                    PuzzleId = assignment.PuzzleId,
                    UserId = userId,
                    ClientId = null,
                    Seconds = seconds,
                    WrongMoves = assignment.WrongMoves,
                    UsedHint = assignment.UsedHint,
                    Score = score,
                    CountryCode = countryCode,
                    PlayedOn = today,
                    SubmittedAtUtc = now
                };

                _context.PuzzleAttempts.Add(attempt);

                await _context.SaveChangesAsync(cancellationToken);

                var bonusRating = await _context.Puzzles.AsNoTracking()
                    .Where(x => x.Id == assignment.PuzzleId)
                    .Select(x => x.Rating)
                    .FirstAsync(cancellationToken);
                await ProfileProgression.AwardAsync(
                    _context, userId, attempt, "bonus",
                    ProfileProgression.DifficultyBonus(bonusRating),
                    assignment.WrongMoves, assignment.UsedHint, cancellationToken);

                assignment.PuzzleAttemptId = attempt.Id;
                assignment.IsCompleted = true;

                await CreateLeaderboardOutboxEntriesAsync(
                    attempt.Id,
                    userId,
                    today,
                    countryCode,
                    cancellationToken);

                await _context.SaveChangesAsync(cancellationToken);

                await transaction.CommitAsync(cancellationToken);
                _outboxSignal?.Notify();

                _logger.LogInformation(
                    "Bonus puzzle result saved. UserId: {UserId}, PuzzleId: {PuzzleId}, Score: {Score}",
                    userId,
                    assignment.PuzzleId,
                    score);

                return new BonusPuzzleSubmitResponse
                {
                    Score = score,
                    Seconds = seconds,
                    IsCompleted = true,
                    Message = "Bonus puanınız kaydedildi."
                };
            }
            catch
            {
                await transaction.RollbackAsync(cancellationToken);
                throw;
            }
        }

        // ---------------------------------------------------------
        // GÜNLÜK OTURUMU SONUÇLANDIRMA
        // ---------------------------------------------------------

        private async Task<(decimal Score, bool OutboxCreated)> FinalizeDailySessionAsync(
            PuzzleGameSession session,
            CachedPuzzle cachedPuzzle,
            DateOnly today,
            CancellationToken cancellationToken)
        {
            if (!session.IsCompleted)
                throw new AppException(409, "SESSION_NOT_COMPLETED");

            // Her oturum kendi puanını alır.
            decimal score = CalculateDailySessionScore(session, cachedPuzzle);
            await _context.SaveChangesAsync(cancellationToken);

            // Aynı bulmacayı tamamlayan oturumları sıraya al.
            // Kilit transaction tamamlanana kadar tutulur.
            var lockedPuzzle = await _context.Puzzles
                .FromSqlInterpolated(
                    $"""
                    SELECT *
                    FROM "Puzzles"
                    WHERE "Id" = {session.PuzzleId}
                    FOR UPDATE
                    """)
                .AsNoTracking()
                .FirstOrDefaultAsync(cancellationToken);

            if (lockedPuzzle == null)
                throw new KeyNotFoundException("PUZZLE_NOT_FOUND");

            var previousQuery = _context.PuzzleAttempts
                .Where(x =>
                    x.PuzzleId == session.PuzzleId &&
                    x.PlayedOn == today);

            previousQuery = session.UserId.HasValue
                ? previousQuery.Where(x =>
                    x.UserId == session.UserId.Value)
                : previousQuery.Where(x =>
                    x.UserId == null &&
                    x.ClientId == session.ClientId);

            var previousAttempt = await previousQuery
                .FirstOrDefaultAsync(cancellationToken);

            // Daha önce başarılı çözüm varsa yeni PuzzleAttempt,
            // leaderboard veya bonus kaydı oluşturma.
            if (previousAttempt != null)
                return (score, false);

            var seconds = CalculateDailySessionSeconds(session);
            var completedAt = session.CompletedAtUtc ?? DateTime.UtcNow;

            var countryCode = session.UserId.HasValue
                ? session.CountryCode
                : null;

            var attempt = new PuzzleAttempt
            {
                PuzzleId = session.PuzzleId,
                UserId = session.UserId,
                ClientId = session.UserId.HasValue
                    ? null
                    : session.ClientId,
                Seconds = seconds,
                WrongMoves = session.WrongMoves,
                UsedHint = session.UsedHint,
                Score = score,
                CountryCode = countryCode,
                PlayedOn = today,
                SubmittedAtUtc = completedAt
            };

            _context.PuzzleAttempts.Add(attempt);

            await _context.SaveChangesAsync(cancellationToken);

            // Yalnızca kayıtlı kullanıcılar leaderboard sistemine dahil edilir.
            // Misafirlerin PuzzleAttempt kayıtları tutulur ancak Outbox oluşturulmaz.
            if (session.UserId.HasValue)
            {
                var rating = await _context.Puzzles.AsNoTracking()
                    .Where(x => x.Id == session.PuzzleId)
                    .Select(x => x.Rating)
                    .FirstAsync(cancellationToken);
                await ProfileProgression.AwardAsync(
                    _context, session.UserId.Value, attempt, "daily",
                    ProfileProgression.DifficultyBonus(rating),
                    session.WrongMoves, session.UsedHint, cancellationToken);
                await CreateLeaderboardOutboxEntriesAsync(
                    attempt.Id,
                    session.UserId.Value,
                    today,
                    countryCode,
                    cancellationToken);

                await _context.SaveChangesAsync(cancellationToken);

            }

            _logger.LogInformation(
                "Daily puzzle result saved. PuzzleId: {PuzzleId}, UserId: {UserId}, SessionId: {SessionId}, Score: {Score}",
                session.PuzzleId,
                session.UserId,
                session.Id,
                score);

            return (score, session.UserId.HasValue);
        }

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
                    !x.UsedHint)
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

        // ---------------------------------------------------------
        // LEADERBOARD OUTBOX
        // Yalnızca kayıtlı kullanıcılar için oluşturulur.
        // ---------------------------------------------------------

        private async Task CreateLeaderboardOutboxEntriesAsync(
            int puzzleAttemptId,
            int userId,
            DateOnly today,
            string? countryCode,
            CancellationToken cancellationToken)
        {
            string leaderboardIdentity = $"user:{userId}";

            var outboxEntry = new LeaderboardCacheOutbox
            {
                PuzzleAttemptId = puzzleAttemptId,
                ClientId = leaderboardIdentity,
                UserId = userId,
                CreatedAtUtc = DateTime.UtcNow
            };

            _context.LeaderboardCacheOutboxes.Add(outboxEntry);

            var dailyPeriod = (
                Period: "daily",
                PeriodKey: today.ToString("yyyy-MM-dd"),
                StartDate: today);

            int daysSinceMonday = ((int)today.DayOfWeek + 6) % 7;
            var weeklyStartDate = today.AddDays(-daysSinceMonday);

            int isoYear = ISOWeek.GetYear(
                today.ToDateTime(TimeOnly.MinValue));

            int isoWeek = ISOWeek.GetWeekOfYear(
                today.ToDateTime(TimeOnly.MinValue));

            var weeklyPeriod = (
                Period: "weekly",
                PeriodKey: $"{isoYear}-W{isoWeek:D2}",
                StartDate: weeklyStartDate);

            var monthlyStartDate = new DateOnly(
                today.Year,
                today.Month,
                1);

            var monthlyPeriod = (
                Period: "monthly",
                PeriodKey: today.ToString("yyyy-MM"),
                StartDate: monthlyStartDate);

            var allTimePeriod = (
                Period: "alltime",
                PeriodKey: "all",
                StartDate: DateOnly.MinValue);

            var periods = new[]
            {
                dailyPeriod,
                weeklyPeriod,
                monthlyPeriod,
                allTimePeriod
            };

            foreach (var period in periods)
            {
                await CreateLeaderboardOutboxDeliveryAsync(
                    outboxEntry,
                    period.Period,
                    period.PeriodKey,
                    period.StartDate,
                    today,
                    userId,
                    null,
                    cancellationToken);

                if (countryCode != null)
                {
                    await CreateLeaderboardOutboxDeliveryAsync(
                        outboxEntry,
                        period.Period,
                        period.PeriodKey,
                        period.StartDate,
                        today,
                        userId,
                        countryCode,
                        cancellationToken);
                }
            }
        }

        private async Task CreateLeaderboardOutboxDeliveryAsync(
            LeaderboardCacheOutbox outboxEntry,
            string period,
            string periodKey,
            DateOnly startDate,
            DateOnly today,
            int userId,
            string? countryCode,
            CancellationToken cancellationToken)
        {
            // Yalnızca ilgili kayıtlı kullanıcının puanları toplanır.
            var query = _context.PuzzleAttempts
                .AsNoTracking()
                .Where(a =>
                    a.UserId == userId &&
                    a.PlayedOn >= startDate &&
                    a.PlayedOn <= today);

            if (countryCode != null)
                query = query.Where(a => a.CountryCode == countryCode);

            var aggregate = await query
                .GroupBy(a => 1)
                .Select(group => new
                {
                    TotalScore = group.Sum(a => a.Score),
                    SolvedCount = group.Count()
                })
                .FirstOrDefaultAsync(cancellationToken);

            if (aggregate == null)
                return;

            string cacheKey =
                $"DailyChessPuzzle_leaderboard:v3:{period}:{periodKey}:{countryCode ?? "global"}";

            var delivery = new LeaderboardCacheOutboxDelivery
            {
                Outbox = outboxEntry,
                TargetClientId = $"user:{userId}",
                TargetUserId = userId,
                IsRemoval = false,
                Period = period,
                PeriodKey = periodKey,
                CountryCode = countryCode,
                CacheKey = cacheKey,
                TotalScore = aggregate.TotalScore,
                SolvedCount = aggregate.SolvedCount,
                Status = LeaderboardCacheOutboxDeliveryStatus.Pending,
                RetryCount = 0,
                CreatedAtUtc = DateTime.UtcNow
            };

            _context.LeaderboardCacheOutboxDeliveries.Add(delivery);
        }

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

        private bool IsBonusTimeExpired(
            BonusPuzzleAssignment assignment,
            DateTime? currentTimeUtc = null)
        {
            if (!assignment.StartedAtUtc.HasValue)
                return false;

            if (assignment.CompletedAtUtc.HasValue)
            {
                return (
                    assignment.CompletedAtUtc.Value -
                    assignment.StartedAtUtc.Value
                ).TotalSeconds >= BonusDurationSeconds;
            }

            var now = currentTimeUtc ?? DateTime.UtcNow;

            return (
                now - assignment.StartedAtUtc.Value
            ).TotalSeconds >= BonusDurationSeconds;
        }

        private int GetBonusRemainingSeconds(
            BonusPuzzleAssignment assignment)
        {
            if (!assignment.StartedAtUtc.HasValue)
                return BonusDurationSeconds;

            if (assignment.IsCompleted ||
                assignment.CompletedAtUtc.HasValue)
                return 0;

            var elapsed = (
                DateTime.UtcNow - assignment.StartedAtUtc.Value
            ).TotalSeconds;

            return Math.Clamp(
                (int)Math.Ceiling(BonusDurationSeconds - elapsed),
                0,
                BonusDurationSeconds);
        }

        private BonusPuzzleResponse CreateBonusResponse(
            BonusPuzzleAssignment assignment, CachedPuzzle cachedPuzzle)
        {
            var moves = cachedPuzzle.Moves;

            var playedMoveCount = Math.Clamp(
                assignment.CurrentMoveIndex,
                0,
                moves.Length);

            var isExpired = assignment.StartedAtUtc.HasValue &&
                            assignment.PuzzleAttempt == null &&
                            IsBonusTimeExpired(assignment);

            return new BonusPuzzleResponse
            {
                IsEligible = true,
                IsCompleted = assignment.IsCompleted,
                IsExpired = isExpired,
                PuzzleId = assignment.PuzzleId,
                Fen = assignment.StartedAtUtc.HasValue
                    ? cachedPuzzle.Fen
                    : null,
                PlayedMoves = moves.Take(playedMoveCount).ToList(),
                CurrentMoveIndex = assignment.CurrentMoveIndex,
                WrongMoves = assignment.WrongMoves,
                UsedHint = assignment.UsedHint,
                StartedAtUtc = assignment.StartedAtUtc,
                CompletedAtUtc = assignment.CompletedAtUtc,
                RemainingSeconds = GetBonusRemainingSeconds(assignment),
                Score = assignment.PuzzleAttempt?.Score
            };
        }

        private static string GetDifficulty(int rating) => PuzzleDifficulty.NameFor(rating);
    }
}
