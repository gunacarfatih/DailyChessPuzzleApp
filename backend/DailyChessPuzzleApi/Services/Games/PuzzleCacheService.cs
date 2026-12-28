using System.Collections.Immutable;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Internal;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Games;

public sealed class PuzzleCacheService :
    IPuzzleCacheService,
    IDisposable
{
    private const int LockCount = 256;

    private readonly IServiceScopeFactory _scopeFactory;
    private readonly ILogger<PuzzleCacheService> _logger;
    private readonly PuzzleCacheSettings _settings;
    private readonly MemoryCache _cache;

    private readonly SemaphoreSlim[] _locks =
        Enumerable.Range(0, LockCount)
            .Select(_ => new SemaphoreSlim(1, 1))
            .ToArray();

    public PuzzleCacheService(
        IServiceScopeFactory scopeFactory,
        IOptions<PuzzleCacheSettings> options,
        ILogger<PuzzleCacheService> logger,
        TimeProvider? timeProvider = null)
    {
        _scopeFactory = scopeFactory;
        _logger = logger;
        _settings = options.Value;

        if (_settings.MaxEntries <= 0 ||
            _settings.SlidingExpirationMinutes <= 0 ||
            _settings.AbsoluteExpirationMinutes <= 0 ||
            _settings.SlidingExpirationMinutes >
                _settings.AbsoluteExpirationMinutes)
        {
            throw new InvalidOperationException(
                "Invalid puzzle cache settings.");
        }

        _cache = new MemoryCache(
            new MemoryCacheOptions
            {
                SizeLimit = _settings.MaxEntries,

                Clock = new CacheClock(
                    timeProvider ?? TimeProvider.System)
            });
    }

    public async Task<CachedPuzzle?> GetAsync(
        int puzzleId,
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();

        if (puzzleId <= 0)
        {
            return null;
        }

        var cacheKey = puzzleId;

        if (_cache.TryGetValue<CachedPuzzle>(
                cacheKey,
                out var cachedPuzzle))
        {
            PuzzleCacheMetrics.CacheHits.Add(1);

            return cachedPuzzle;
        }

        var gate = GetLock(puzzleId);

        await gate.WaitAsync(cancellationToken);

        try
        {
            // Another request may have populated the cache.
            if (_cache.TryGetValue<CachedPuzzle>(
                    cacheKey,
                    out cachedPuzzle))
            {
                PuzzleCacheMetrics.CoalescedHits.Add(1);

                return cachedPuzzle;
            }

            await using var scope =
                _scopeFactory.CreateAsyncScope();

            var dbContext = scope.ServiceProvider
                .GetRequiredService<ApplicationDbContext>();

            PuzzleCacheMetrics.DatabaseLoads.Add(1);

            var puzzle = await dbContext.Puzzles
                .AsNoTracking()
                .Where(p => p.Id == puzzleId)
                .Select(p => new
                {
                    p.Id,
                    p.Fen,
                    p.Moves,
                    p.Rating,
                    p.IsActive
                })
                .SingleOrDefaultAsync(cancellationToken);

            if (puzzle is null)
            {
                PuzzleCacheMetrics.NotFound.Add(1);

                return null;
            }

            var moves = puzzle.Moves
                .Split(
                    ' ',
                    StringSplitOptions.RemoveEmptyEntries |
                    StringSplitOptions.TrimEntries)
                .ToImmutableArray();

            cachedPuzzle = new CachedPuzzle(
                puzzle.Id,
                puzzle.Fen,
                moves,
                puzzle.Rating,
                puzzle.IsActive);

            var entryOptions = new MemoryCacheEntryOptions
            {
                Size = 1,

                SlidingExpiration =
                    TimeSpan.FromMinutes(
                        _settings.SlidingExpirationMinutes),

                AbsoluteExpirationRelativeToNow =
                    TimeSpan.FromMinutes(
                        _settings.AbsoluteExpirationMinutes)
            };

            _cache.Set(
                cacheKey,
                cachedPuzzle,
                entryOptions);

            _logger.LogDebug(
                "Puzzle {PuzzleId} loaded into memory cache.",
                puzzleId);

            return cachedPuzzle;
        }
        finally
        {
            gate.Release();
        }
    }

    public void Invalidate(int puzzleId)
    {
        if (puzzleId <= 0)
        {
            return;
        }

        var gate = GetLock(puzzleId);

        gate.Wait();

        try
        {
            _cache.Remove(puzzleId);

            PuzzleCacheMetrics.Invalidations.Add(1);

            _logger.LogDebug(
                "Puzzle {PuzzleId} invalidated from memory cache.",
                puzzleId);
        }
        finally
        {
            gate.Release();
        }
    }

    private SemaphoreSlim GetLock(int puzzleId)
    {
        return _locks[puzzleId % LockCount];
    }


    public void Dispose()
    {
        _cache.Dispose();

        foreach (var gate in _locks)
        {
            gate.Dispose();
        }
    }

    private sealed class CacheClock : ISystemClock
    {
        private readonly TimeProvider _timeProvider;

        public CacheClock(TimeProvider timeProvider)
        {
            _timeProvider = timeProvider;
        }

        public DateTimeOffset UtcNow =>
            _timeProvider.GetUtcNow();
    }
}
