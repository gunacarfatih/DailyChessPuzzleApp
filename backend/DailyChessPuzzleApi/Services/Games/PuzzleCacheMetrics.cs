using System.Diagnostics.Metrics;

namespace DailyChessPuzzleApi.Services.Games;

internal static class PuzzleCacheMetrics
{
    internal const string MeterName =
        "Checkrix.PuzzleCache";

    private static readonly Meter Meter =
        new(MeterName, "1.0.0");

    internal static readonly Counter<long> CacheHits =
        Meter.CreateCounter<long>(
            "checkrix.puzzle_cache.hits",
            description:
                "Requests served by the initial cache lookup.");

    internal static readonly Counter<long> CoalescedHits =
        Meter.CreateCounter<long>(
            "checkrix.puzzle_cache.coalesced_hits",
            description:
                "Requests served after another request populated the cache.");

    internal static readonly Counter<long> DatabaseLoads =
        Meter.CreateCounter<long>(
            "checkrix.puzzle_cache.database_loads",
            description:
                "Database puzzle load attempts.");

    internal static readonly Counter<long> NotFound =
        Meter.CreateCounter<long>(
            "checkrix.puzzle_cache.not_found",
            description:
                "Database lookups that returned no puzzle.");

    internal static readonly Counter<long> Invalidations =
        Meter.CreateCounter<long>(
            "checkrix.puzzle_cache.invalidation_requests",
            description:
                "Cache invalidation requests for positive puzzle IDs.");
}
