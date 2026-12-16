using System.Text.Json;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Rush;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Models.Rush;
using DailyChessPuzzleApi.Services.Games;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Rush;

public sealed partial class RushService(
    ApplicationDbContext context,
    IRushSessionStore store,
    IRushPuzzleSelector selector,
    IPuzzleCacheService puzzleCache,
    PuzzleMoveValidator moveValidator,
    RushRules rules,
    RushResultFinalizer finalizer) : IRushService
{
    private static readonly JsonSerializerOptions JsonOptions =
        new(JsonSerializerDefaults.Web);

    public async Task<RushSessionResponse> StartAsync(
        int durationSeconds,
        int? userId,
        string? clientId,
        CancellationToken cancellationToken = default)
    {
        if (!rules.IsAllowedDuration(durationSeconds))
            throw new AppException(400, "INVALID_RUSH_DURATION");

        if (!userId.HasValue &&
            string.IsNullOrWhiteSpace(clientId))
            throw new AppException(400, "CLIENT_ID_REQUIRED");

        string? countryCode = null;

        if (userId.HasValue)
        {
            var user = await context.Users.AsNoTracking()
                .Where(x => x.Id == userId.Value)
                .Select(x => new { x.CountryCode })
                .SingleOrDefaultAsync(cancellationToken);

            if (user == null)
                throw new AppException(401, "INVALID_ACCESS_TOKEN");

            countryCode = user.CountryCode;
        }

        var existing = await TryResumeAsync(
            durationSeconds,
            userId,
            clientId,
            cancellationToken);

        if (existing != null)
            return existing;

        var puzzle = await SelectPuzzleAsync(
            0, [], cancellationToken);

        if (puzzle == null)
            throw new AppException(503, "RUSH_PUZZLE_UNAVAILABLE");

        var now = DateTime.UtcNow;

        var session = new RushSession
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            ClientId = userId.HasValue ? null : clientId,
            CountryCode = countryCode,
            DurationSeconds = durationSeconds,
            CurrentPuzzleId = puzzle.Id,
            CurrentMoveIndex = 1,
            UsedPuzzleIds = [puzzle.Id],
            StartedAtUtc = now,
            DeadlineUtc = now.AddSeconds(durationSeconds)
        };

        if (!await store.CreateAsync(session))
        {
            var resumed = await TryResumeAsync(
                durationSeconds,
                userId,
                clientId,
                cancellationToken);

            if (resumed != null)
                return resumed;

            throw new AppException(
                409, "RUSH_ACTIVE_SESSION_EXISTS");
        }

        return CreateResponse(session, puzzle);
    }

    private async Task<RushSessionResponse?> TryResumeAsync(
        int durationSeconds,
        int? userId,
        string? clientId,
        CancellationToken cancellationToken)
    {
        cancellationToken.ThrowIfCancellationRequested();

        var active = await store.GetActiveAsync(
            userId, clientId);

        if (active == null)
            return null;

        var response = await GetAsync(
            active.Id,
            userId,
            clientId,
            cancellationToken);

        if (response.Status != RushSessionStatus.Active)
            return null;

        if (response.DurationSeconds != durationSeconds)
        {
            throw new AppException(
                409, "RUSH_ACTIVE_SESSION_EXISTS");
        }

        return response;
    }

    public async Task<RushSessionResponse> GetAsync(
        Guid sessionId,
        int? userId,
        string? clientId,
        CancellationToken cancellationToken = default)
    {
        await GetOwnedSessionAsync(
            sessionId, userId, clientId, cancellationToken);

        await RecoverAsync(sessionId, cancellationToken);

        var session = await GetOwnedSessionAsync(
            sessionId, userId, clientId, cancellationToken);

        var puzzle = session.Status == RushSessionStatus.Active
            ? await LoadPuzzleAsync(
                session.CurrentPuzzleId, cancellationToken)
            : null;

        return CreateResponse(session, puzzle);
    }

    private async Task<RushSession> GetOwnedSessionAsync(
        Guid sessionId,
        int? userId,
        string? clientId,
        CancellationToken cancellationToken)
    {
        cancellationToken.ThrowIfCancellationRequested();

        if (sessionId == Guid.Empty)
            throw new AppException(404, "RUSH_SESSION_NOT_FOUND");

        var session = await store.GetAsync(sessionId);

        if (session == null ||
            session.UserId != userId ||
            (!userId.HasValue &&
                (string.IsNullOrWhiteSpace(clientId) ||
                 !string.Equals(
                    session.ClientId,
                    clientId,
                    StringComparison.Ordinal))))
        {
            throw new AppException(404, "RUSH_SESSION_NOT_FOUND");
        }

        if (userId.HasValue &&
            !await context.Users.AsNoTracking()
                .AnyAsync(
                    x => x.Id == userId.Value,
                    cancellationToken))
        {
            throw new AppException(401, "INVALID_ACCESS_TOKEN");
        }

        return session;
    }

    private async Task<CachedPuzzle> LoadPuzzleAsync(
        int puzzleId,
        CancellationToken cancellationToken)
    {
        return await puzzleCache.GetAsync(
            puzzleId, cancellationToken)
            ?? throw new AppException(503, "RUSH_PUZZLE_UNAVAILABLE");
    }

    private async Task<CachedPuzzle?> SelectPuzzleAsync(
        int score,
        IReadOnlyCollection<int> usedIds,
        CancellationToken cancellationToken)
    {
        var excluded = usedIds.ToHashSet();

        for (int attempt = 0; attempt < 32; attempt++)
        {
            var id = await selector.SelectNextAsync(
                score,
                excluded,
                DateOnly.FromDateTime(DateTime.UtcNow),
                cancellationToken);

            if (!id.HasValue)
                return null;

            var puzzle = await puzzleCache.GetAsync(
                id.Value, cancellationToken);

            if (puzzle != null &&
                puzzle.IsActive &&
                puzzle.Moves.Length >= 2 &&
                puzzle.Moves.Length % 2 == 0)
            {
                return puzzle;
            }

            excluded.Add(id.Value);
        }

        throw new AppException(503, "RUSH_PUZZLE_UNAVAILABLE");
    }

    private RushSessionResponse CreateResponse(
        RushSession session,
        CachedPuzzle? puzzle,
        bool? isCorrect = null,
        bool puzzleSolved = false,
        string? opponentMove = null,
        long? version = null)
    {
        RushPuzzleDto? puzzleDto = null;

        if (session.Status == RushSessionStatus.Active &&
            puzzle != null)
        {
            puzzleDto = new RushPuzzleDto(
                puzzle.Id,
                puzzle.Fen,
                puzzle.Rating,
                puzzle.Moves
                    .Take(session.CurrentMoveIndex)
                    .ToArray(),
                session.CurrentMoveIndex);
        }

        return new RushSessionResponse(
            session.Id,
            session.DurationSeconds,
            session.Score,
            session.WrongMoves,
            session.StartedAtUtc,
            session.DeadlineUtc,
            session.Status,
            version ?? session.Version,
            puzzleDto,
            isCorrect,
            puzzleSolved,
            opponentMove,
            rules.GetMaximumWrongMoves(session.DurationSeconds));
    }

    private static void Complete(
        RushSession session,
        RushSessionStatus status,
        DateTime completedAtUtc)
    {
        session.Status = status;
        session.CompletedAtUtc = completedAtUtc;
    }
}
