using System.Data.Common;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging.Abstractions;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class RefreshTokenCleanupTests
{
    [PostgresFact]
    public async Task Startup_cleanup_removes_expired_tokens_and_preserves_unexpired_family_history()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        await using var seed = database.CreateContext();
        var user = new User { Email = "cleanup@example.test", Username = "cleanup", FirstName = "Test", LastName = "User", CreatedAtUtc = DateTime.UtcNow };
        seed.Users.Add(user);
        await seed.SaveChangesAsync();
        var now = DateTime.UtcNow;
        foreach (var (name, expiry, revoked) in new[]{("expired", -1, false),("active", 1, false),("rotated", 1, true)})
            seed.RefreshTokens.Add(new RefreshToken { UserId = user.Id, TokenHash = name, FamilyId = Guid.NewGuid(),
                CreatedAtUtc = now.AddDays(-2), ExpiresAtUtc = now.AddDays(expiry), RevokedAtUtc = revoked ? now : null });
        await seed.SaveChangesAsync();
        var observer = new DeleteObserver();
        using var services = new ServiceCollection().AddScoped(_ => database.CreateContext(observer)).BuildServiceProvider();
        using var worker = new RefreshTokenCleanupBackgroundService(services.GetRequiredService<IServiceScopeFactory>(),
            NullLogger<RefreshTokenCleanupBackgroundService>.Instance);
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(15));
        await worker.StartAsync(timeout.Token);
        await observer.Completed.Task.WaitAsync(timeout.Token);
        await worker.StopAsync(timeout.Token);
        var remaining = await seed.RefreshTokens.AsNoTracking().OrderBy(t => t.TokenHash).Select(t => t.TokenHash).ToListAsync();
        Assert.Equal(new[] {"active","rotated"}, remaining);
    }

    private sealed class DeleteObserver : DbCommandInterceptor
    {
        public TaskCompletionSource Completed { get; } = new(TaskCreationOptions.RunContinuationsAsynchronously);
        public override ValueTask<int> NonQueryExecutedAsync(DbCommand command, CommandExecutedEventData eventData,
            int result, CancellationToken cancellationToken = default)
        {
            if (command.CommandText.Contains("DELETE FROM", StringComparison.OrdinalIgnoreCase)) Completed.TrySetResult();
            return base.NonQueryExecutedAsync(command, eventData, result, cancellationToken);
        }
    }
}
