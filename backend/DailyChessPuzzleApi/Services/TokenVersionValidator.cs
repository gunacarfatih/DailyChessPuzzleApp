using DailyChessPuzzleApi.Data;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;

namespace DailyChessPuzzleApi.Services;

public sealed class TokenVersionValidator(TimeProvider clock) : IDisposable
{
    // A revoking SQL statement holds conflicting locks for at least one second before it can commit.
    private static readonly TimeSpan Lease = TimeSpan.FromMilliseconds(500);
    private readonly MemoryCache _versions = new(new MemoryCacheOptions { SizeLimit = 16_384 });

    public async Task<bool> IsCurrentAsync(
        ApplicationDbContext database, int userId, int tokenVersion, CancellationToken cancellationToken)
    {
        cancellationToken.ThrowIfCancellationRequested();

        if (_versions.TryGetValue<VersionLease>(userId, out var cached) &&
            cached != null && Remaining(cached) > TimeSpan.Zero)
        {
            return cached.Version == tokenVersion;
        }

        // Measure from before taking the share lock. A slow read must not create a new lease
        // based on when its response reaches this process.
        var startedAt = clock.GetTimestamp();
        var startedUtc = clock.GetUtcNow();
        var rows = await database.Database.SqlQuery<VersionRow>($"""
            SELECT u."TokenVersion" AS "Version",
                EXISTS (
                    SELECT 1 FROM pg_catalog.pg_trigger t
                    WHERE t.tgrelid = u.tableoid
                      AND t.tgname = 'checkrix_token_version_cache_fence_v1'
                      AND t.tgenabled = 'A'
                ) AS "CacheFenced"
            FROM "Users" AS u
            WHERE u."Id" = {userId}
              AND u."EmailVerified" = TRUE
            FOR SHARE OF u
            """).ToListAsync(cancellationToken);

        var row = rows.SingleOrDefault();
        if (row == null)
            return false;

        if (row.CacheFenced && row.Version == tokenVersion)
        {
            var lease = new VersionLease(row.Version, startedAt, startedUtc);
            var remaining = Remaining(lease);
            if (remaining > TimeSpan.Zero)
                _versions.Set(userId, lease, new MemoryCacheEntryOptions
                {
                    AbsoluteExpirationRelativeToNow = remaining,
                    Size = 1
                });
        }

        return row.Version == tokenVersion;
    }

    private TimeSpan Remaining(VersionLease cached)
    {
        var wallElapsed = clock.GetUtcNow() - cached.StartedUtc;
        var monotonicElapsed = clock.GetElapsedTime(cached.StartedAt);
        if (wallElapsed < TimeSpan.Zero || monotonicElapsed < TimeSpan.Zero)
            return TimeSpan.Zero;

        return Lease - (wallElapsed > monotonicElapsed ? wallElapsed : monotonicElapsed);
    }

    public void Dispose() => _versions.Dispose();

    private sealed record VersionLease(int Version, long StartedAt, DateTimeOffset StartedUtc);

    private sealed class VersionRow
    {
        public int Version { get; init; }
        public bool CacheFenced { get; init; }
    }
}
