using System.Text.Json;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Practice;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Models.Practice;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Practice;

public sealed partial class PracticeService(
    ApplicationDbContext context,
    IPracticeSessionStore store,
    IPracticePuzzleSelector selector,
    IPuzzleCacheService puzzleCache,
    PracticeGameEngine engine,
    PracticeAttemptWriter writer,
    IPracticeAttemptRecovery recovery,
    IOptions<PracticeSettings> options,
    ILogger<PracticeService> logger)
    : IPracticeService
{
    private static readonly JsonSerializerOptions JsonOptions =
        new(JsonSerializerDefaults.Web);

    public async Task<PracticeSessionResponse> StartAsync(
        PracticeStartRequest request,
        int? userId,
        string? clientId,
        CancellationToken cancellationToken = default)
    {
        await ValidateOwnerAsync(
            userId, clientId, cancellationToken);

        if (request.Difficulty.HasValue &&
            !Enum.IsDefined(request.Difficulty.Value))
        {
            throw Error(400, "PRACTICE_INVALID_DIFFICULTY");
        }

        if (request.Themes is null ||
            request.Themes.Length >
                options.Value.MaximumSelectedThemes ||
            request.Themes.Any(x =>
                x is null ||
                x.Length > options.Value.MaximumThemeLength))
        {
            throw Error(400, "PRACTICE_INVALID_THEMES");
        }

        string[] themes;

        try
        {
            themes = PracticeThemeCatalog.Normalize(
                request.Themes,
                options.Value.MaximumSelectedThemes)
                .ToArray();
        }
        catch (ArgumentException)
        {
            throw Error(400, "PRACTICE_INVALID_THEMES");
        }

        var existing = await store.GetActiveAsync(
            userId, clientId);

        if (existing is not null)
        {
            return await ResumeAsync(
                existing,
                request.Difficulty,
                themes,
                cancellationToken);
        }

        var puzzle = await SelectPuzzleAsync(
            request.Difficulty,
            themes,
            [],
            cancellationToken);

        if (puzzle is null)
            throw Error(404, "PRACTICE_POOL_EXHAUSTED");

        var now = DateTime.UtcNow;

        var session = new PracticeSession
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            ClientId = userId.HasValue ? null : clientId,
            Difficulty = request.Difficulty,
            Themes = themes.ToList(),
            CurrentPuzzleId = puzzle.Id,
            UsedPuzzleIds = [puzzle.Id],
            CurrentMoveIndex = 1,
            StartedAtUtc = now,
            PuzzleStartedAtUtc = now,
            LastActivityAtUtc = now
        };

        if (!await store.CreateAsync(session))
        {
            existing = await store.GetActiveAsync(
                userId, clientId);

            if (existing is not null)
            {
                return await ResumeAsync(
                    existing,
                    request.Difficulty,
                    themes,
                    cancellationToken);
            }

            throw Error(409, "PRACTICE_ACTIVE_SESSION_EXISTS");
        }

        return CreateResponse(session, puzzle);
    }

    public async Task<PracticeSessionResponse> GetAsync(
        Guid sessionId,
        int? userId,
        string? clientId,
        CancellationToken cancellationToken = default)
    {
        var session = await GetOwnedSessionAsync(
            sessionId, userId, clientId, cancellationToken);

        var puzzle = session.Status ==
            PracticeSessionStatus.Active
            ? await LoadPuzzleAsync(
                session.CurrentPuzzleId,
                cancellationToken)
            : null;

        return CreateResponse(session, puzzle);
    }

    private async Task<PracticeSessionResponse> ResumeAsync(
        PracticeSession session,
        PracticeDifficulty? difficulty,
        string[] themes,
        CancellationToken cancellationToken)
    {
        if (session.Difficulty != difficulty ||
            !session.Themes.SequenceEqual(
                themes, StringComparer.Ordinal))
        {
            throw Error(409, "PRACTICE_ACTIVE_SESSION_EXISTS");
        }

        var puzzle = await LoadPuzzleAsync(
            session.CurrentPuzzleId, cancellationToken);

        return CreateResponse(session, puzzle);
    }

    private async Task ValidateOwnerAsync(
        int? userId,
        string? clientId,
        CancellationToken cancellationToken)
    {
        if (userId.HasValue)
        {
            if (userId.Value <= 0 ||
                !await context.Users.AnyAsync(
                    x => x.Id == userId.Value,
                    cancellationToken))
            {
                throw Error(401, "INVALID_ACCESS_TOKEN");
            }

            return;
        }

        if (string.IsNullOrWhiteSpace(clientId) ||
            clientId.Length > 100)
        {
            throw Error(400, "PRACTICE_INVALID_CLIENT_ID");
        }
    }

    private async Task<PracticeSession> GetOwnedSessionAsync(
        Guid sessionId,
        int? userId,
        string? clientId,
        CancellationToken cancellationToken)
    {
        await ValidateOwnerAsync(
            userId, clientId, cancellationToken);

        var session = await store.GetAsync(sessionId);

        if (session is null ||
            session.UserId != userId ||
            (!userId.HasValue &&
                !string.Equals(
                    session.ClientId,
                    clientId,
                    StringComparison.Ordinal)))
        {
            throw Error(404, "PRACTICE_SESSION_NOT_FOUND");
        }

        return session;
    }

    private async Task<CachedPuzzle> LoadPuzzleAsync(
        int puzzleId,
        CancellationToken cancellationToken)
    {
        var puzzle = await puzzleCache.GetAsync(
            puzzleId, cancellationToken);

        if (puzzle is null ||
            !puzzle.IsActive ||
            puzzle.Moves.Length < 2 ||
            puzzle.Moves.Length % 2 != 0)
        {
            throw Error(503, "PRACTICE_PUZZLE_UNAVAILABLE");
        }

        return puzzle;
    }

    private async Task<CachedPuzzle?> SelectPuzzleAsync(
        PracticeDifficulty? difficulty,
        IReadOnlyCollection<string> themes,
        IReadOnlyCollection<int> usedIds,
        CancellationToken cancellationToken)
    {
        var excluded = usedIds.ToHashSet();

        for (var attempt = 0; attempt < 32; attempt++)
        {
            var id = await selector.SelectNextAsync(
                difficulty,
                themes,
                excluded,
                DateOnly.FromDateTime(DateTime.UtcNow),
                cancellationToken);

            if (!id.HasValue)
                return null;

            var puzzle = await puzzleCache.GetAsync(
                id.Value, cancellationToken);

            if (puzzle is not null &&
                puzzle.IsActive &&
                puzzle.Moves.Length >= 2 &&
                puzzle.Moves.Length % 2 == 0)
            {
                return puzzle;
            }

            excluded.Add(id.Value);
        }

        throw Error(503, "PRACTICE_PUZZLE_UNAVAILABLE");
    }

    private static PracticeSessionResponse CreateResponse(
        PracticeSession session,
        CachedPuzzle? puzzle,
        bool? isCorrect = null,
        string? opponentMove = null,
        string? hintMove = null,
        string[]? solution = null,
        long? version = null)
    {
        PracticePuzzleDto? dto = null;

        if (puzzle is not null)
        {
            if (session.CurrentOutcome ==
                PracticePuzzleOutcome.SolutionRevealed)
            {
                solution ??= puzzle.Moves
                    .Skip(session.CurrentMoveIndex)
                    .ToArray();
            }

            if (!session.CurrentOutcome.HasValue &&
                session.CurrentMoveIndex < puzzle.Moves.Length &&
                session.HintedMoveIndices.Contains(
                    session.CurrentMoveIndex))
            {
                hintMove ??=
                    puzzle.Moves[session.CurrentMoveIndex];
            }
        }

        if (puzzle is not null)
        {
            dto = new PracticePuzzleDto(
                puzzle.Id,
                puzzle.Fen,
                puzzle.Rating,
                puzzle.Moves
                    .Take(session.CurrentMoveIndex)
                    .ToArray(),
                session.CurrentMoveIndex,
                session.CurrentWrongMoves,
                session.CurrentHintCount,
                session.CurrentOutcome);
        }

        return new PracticeSessionResponse(
            session.Id,
            version ?? session.Version,
            session.Status,
            session.Difficulty,
            session.Themes.ToArray(),
            session.SolvedCount,
            session.PerfectCount,
            session.SkippedCount,
            session.RevealedCount,
            session.TotalWrongMoves,
            session.TotalCorrectMoves,
            session.TotalHints,
            dto,
            isCorrect,
            opponentMove,
            hintMove,
            solution);
    }

    private static AppException Error(
        int statusCode, string errorCode)
        => new(statusCode, errorCode);
}