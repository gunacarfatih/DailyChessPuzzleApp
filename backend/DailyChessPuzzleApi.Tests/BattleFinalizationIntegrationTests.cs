using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Services.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class BattleFinalizationIntegrationTests
{
    private static readonly IOptions<BattleSettings> Settings =
        Options.Create(new BattleSettings());

    private static RedisBattleSessionStore CreateStore(
        RedisTestDatabase redis)
    {
        return new RedisBattleSessionStore(
            redis.Connection,
            Options.Create(new GameSessionSettings
            {
                KeyPrefix = redis.CreateKey("battle")
            }));
    }

    private static BattleResultFinalizer CreateFinalizer(
        ApplicationDbContext context,
        IBattleSessionStore store,
        IPublicIdService publicIds)
    {
        return new BattleResultFinalizer(
            context,
            store,
            new BattleResultFactory(
                new BattleEloService(Settings)),
            new BattleProfileUpdater(),
            new BattleSystemMessageWriter(
                context,
                new SocialRelationshipQueries(context),
                publicIds),
            new BattleRatingQuotaService(context, Settings),
            Settings);
    }

    private static async Task<BattleSession> PrepareAsync(
        ApplicationDbContext context,
        IBattleSessionStore store,
        BattleMatchType type = BattleMatchType.Ranked,
        bool reserve = true,
        bool cancel = false)
    {
        var users = Enumerable.Range(1, 2)
            .Select(i => new User
            {
                Username = $"finalization-user-{i}",
                FirstName = "Battle",
                LastName = $"Player{i}",
                Email = $"finalization-user-{i}@example.test",
                PasswordHash = "test-password-hash",
                EmailVerified = true,
                CreatedAtUtc = DateTime.UtcNow
            })
            .ToArray();

        context.Users.AddRange(users);
        await context.SaveChangesAsync();

        var session = BattleTestSessions.Create();

        session.Type = type;
        session.PlayerA.UserId = users[0].Id;
        session.PlayerB.UserId = users[1].Id;

        session.CreatedAtUtc = DateTime.UtcNow.AddSeconds(-180);
        session.StartedAtUtc = session.CreatedAtUtc;
        session.DeadlineUtc = session.CreatedAtUtc.AddSeconds(180);

        session.RatingDay =
            type == BattleMatchType.RankedFriendly
                ? DateOnly.FromDateTime(session.CreatedAtUtc)
                : null;

        if (reserve)
        {
            await using var transaction =
                await context.Database.BeginTransactionAsync();

            await new SocialTransactionLocks(context)
                .LockUsersAsync(
                    users[0].Id,
                    users[1].Id,
                    CancellationToken.None);

            var reservation = new BattleMatchReservationService(
                context,
                new BattleRatingQuotaService(context, Settings));

            await reservation.ReserveAsync(session);

            await transaction.CommitAsync();
        }

        Assert.Equal(
            BattleUpdateResult.Success,
            await store.CreateAsync(session));

        session.PlayerA.Score = 100m;
        session.PlayerA.SolvedCount = 1;
        session.PlayerA.CorrectMoves = 1;

        session.Status = cancel
            ? BattleMatchStatus.Cancelled
            : BattleMatchStatus.Completed;

        session.CompletionReason = cancel
            ? BattleCompletionReason.ServerFailure
            : BattleCompletionReason.TimeExpired;

        session.CompletedAtUtc = DateTime.UtcNow;

        session.WinnerUserId = cancel
            ? null
            : session.PlayerA.UserId;

        session.Version++;

        Assert.Equal(
            BattleUpdateResult.Success,
            (await store.TryUpdateAsync(session, 0)).Result);

        context.ChangeTracker.Clear();

        return session;
    }

    private static async Task VerifyAsync(
        ApplicationDbContext context,
        IBattleSessionStore store,
        BattleSession session,
        bool cancelled,
        int expectedRatingChange)
    {
        var match = await context.BattleMatches
            .AsNoTracking()
            .SingleAsync(x => x.Id == session.Id);

        var results = await context.BattlePlayerResults
            .AsNoTracking()
            .Where(x => x.MatchId == session.Id)
            .OrderBy(x => x.PlayerSlot)
            .ToListAsync();

        Assert.Equal(2, results.Count);

        Assert.Equal(
            cancelled
                ? BattleMatchStatus.Cancelled
                : BattleMatchStatus.Completed,
            match.Status);

        Assert.Equal(expectedRatingChange,
            results[0].RatingChange);

        Assert.Equal(-expectedRatingChange,
            results[1].RatingChange);

        var profiles = await context.BattlePlayerProfiles
            .AsNoTracking()
            .ToListAsync();

        if (cancelled)
        {
            Assert.All(results, x =>
                Assert.Equal(BattleOutcome.Cancelled, x.Outcome));

            Assert.Null(match.WinnerUserId);
            Assert.False(match.IsRatingApplied);
            Assert.Empty(profiles);
        }
        else
        {
            Assert.Equal(BattleOutcome.Win, results[0].Outcome);
            Assert.Equal(BattleOutcome.Loss, results[1].Outcome);

            Assert.Equal(session.PlayerA.UserId, match.WinnerUserId);
            Assert.Equal(expectedRatingChange != 0,
                match.IsRatingApplied);

            Assert.Equal(2, profiles.Count);

            var winner = profiles.Single(
                x => x.UserId == session.PlayerA.UserId);

            var loser = profiles.Single(
                x => x.UserId == session.PlayerB.UserId);

            Assert.Equal(1200 + expectedRatingChange, winner.Rating);
            Assert.Equal(1200 - expectedRatingChange, loser.Rating);

            Assert.Equal(1L, winner.TotalSolvedPuzzles);
            Assert.Equal(0L, loser.TotalSolvedPuzzles);

            Assert.Equal(1,
                winner.RankedWins +
                winner.FriendlyWins +
                winner.RankedFriendlyWins);

            Assert.Equal(1,
                loser.RankedLosses +
                loser.FriendlyLosses +
                loser.RankedFriendlyLosses);
        }

        if (session.Type == BattleMatchType.RankedFriendly)
        {
            var quota = await new BattleRatingQuotaService(
                context, Settings)
                .GetAsync(
                    session.PlayerA.UserId,
                    session.PlayerB.UserId,
                    session.RatingDay!.Value);

            Assert.Equal(
                cancelled ? 0 : 1,
                quota.CompletedMatches);

            Assert.Equal(
                cancelled ? 3 : 2,
                quota.RemainingMatches);
        }

        var persisted = await store.GetAsync(session.Id);

        Assert.NotNull(persisted);
        Assert.True(persisted.IsFinalized);
        Assert.Equal(match.Status, persisted.Status);
        Assert.Equal(match.WinnerUserId, persisted.WinnerUserId);

        Assert.Null(await store.GetActiveAsync(
            session.PlayerA.UserId));

        Assert.Null(await store.GetActiveAsync(
            session.PlayerB.UserId));
    }

    private static async Task RunAsync(
        BattleMatchType type,
        bool reserve,
        bool cancel,
        bool concurrent,
        bool repeat,
        int expectedRatingChange)
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        using var factory = new TestWebApplicationFactory(
            database,
            RedisTestDatabase.ConnectionString);

        using var scope = factory.Services.CreateScope();

        var publicIds = scope.ServiceProvider
            .GetRequiredService<IPublicIdService>();

        var store = CreateStore(redis);

        BattleSession session;

        await using (var context = database.CreateContext())
        {
            session = await PrepareAsync(
                context, store, type, reserve, cancel);
        }

        async Task<bool> FinalizeAsync()
        {
            await using var context =
                database.CreateContext();

            return await CreateFinalizer(
                context, store, publicIds)
                .FinalizeAsync(session.Id);
        }

        if (concurrent)
        {
            var results = await Task.WhenAll(
                FinalizeAsync(),
                FinalizeAsync())
                .WaitAsync(TimeSpan.FromSeconds(30));

            Assert.All(results, x => Assert.True(x));
        }
        else
        {
            Assert.True(await FinalizeAsync());
        }

        if (repeat)
        {
            for (var i = 0; i < 5; i++)
            {
                Assert.True(await FinalizeAsync());
            }
        }

        await using var verification =
            database.CreateContext();

        await VerifyAsync(
            verification,
            store,
            session,
            cancel || !reserve,
            expectedRatingChange);
    }

    [PostgresRedisFact]
    public Task Ranked_result_updates_both_players()
        => RunAsync(
            BattleMatchType.Ranked,
            true, false, false, false, 16);

    [PostgresRedisFact]
    public Task Repeated_finalization_does_not_duplicate_rating()
        => RunAsync(
            BattleMatchType.Ranked,
            true, false, false, true, 16);

    [PostgresRedisFact]
    public Task Concurrent_finalization_applies_rating_once()
        => RunAsync(
            BattleMatchType.Ranked,
            true, false, true, true, 16);

    [PostgresRedisFact]
    public Task Friendly_result_does_not_change_rating()
        => RunAsync(
            BattleMatchType.Friendly,
            true, false, false, true, 0);

    [PostgresRedisFact]
    public Task Cancelled_match_does_not_update_profiles()
        => RunAsync(
            BattleMatchType.Ranked,
            true, true, false, true, 0);

    [PostgresRedisFact]
    public Task Missing_reservation_cancels_match_without_rating()
        => RunAsync(
            BattleMatchType.Ranked,
            false, false, false, true, 0);

    [PostgresRedisFact]
    public Task Ranked_friendly_result_uses_reduced_elo()
        => RunAsync(
            BattleMatchType.RankedFriendly,
            true, false, false, false, 8);

    [PostgresRedisFact]
    public Task Ranked_friendly_repeated_finalization_is_idempotent()
        => RunAsync(
            BattleMatchType.RankedFriendly,
            true, false, false, true, 8);

    [PostgresRedisFact]
    public Task Ranked_friendly_concurrent_finalization_is_idempotent()
        => RunAsync(
            BattleMatchType.RankedFriendly,
            true, false, true, true, 8);

    [PostgresRedisFact]
    public Task Cancelled_ranked_friendly_does_not_change_rating()
        => RunAsync(
            BattleMatchType.RankedFriendly,
            true, true, false, true, 0);

    [PostgresRedisFact]
    public Task Unreserved_ranked_friendly_does_not_change_rating()
        => RunAsync(
            BattleMatchType.RankedFriendly,
            false, false, false, true, 0);

    [PostgresRedisFact]
    public async Task Recovery_rolled_back_reservation_cancels_without_rating()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        using var factory = new TestWebApplicationFactory(
            database,
            RedisTestDatabase.ConnectionString);

        using var scope = factory.Services.CreateScope();

        var publicIds = scope.ServiceProvider
            .GetRequiredService<IPublicIdService>();

        var store = CreateStore(redis);

        await using var context = database.CreateContext();

        var session = await PrepareAsync(
            context,
            store,
            reserve: false);

        await using (var transaction =
            await context.Database.BeginTransactionAsync())
        {
            await new SocialTransactionLocks(context)
                .LockUsersAsync(
                    session.PlayerA.UserId,
                    session.PlayerB.UserId,
                    CancellationToken.None);

            var reservation = new BattleMatchReservationService(
                context,
                new BattleRatingQuotaService(context, Settings));

            await reservation.ReserveAsync(session);

            await transaction.RollbackAsync();
        }

        context.ChangeTracker.Clear();

        Assert.False(
            await context.BattleMatches.AnyAsync(
                x => x.Id == session.Id));

        Assert.NotNull(await store.GetAsync(session.Id));

        await CreateFinalizer(context, store, publicIds)
            .FinalizeAsync(session.Id);

        await VerifyAsync(
            context,
            store,
            session,
            cancelled: true,
            expectedRatingChange: 0);
    }

    [PostgresRedisFact]
    public async Task Recovery_failed_database_context_can_retry()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        using var factory = new TestWebApplicationFactory(
            database,
            RedisTestDatabase.ConnectionString);

        using var scope = factory.Services.CreateScope();

        var publicIds = scope.ServiceProvider
            .GetRequiredService<IPublicIdService>();

        var store = CreateStore(redis);

        BattleSession session;

        await using (var context = database.CreateContext())
        {
            session = await PrepareAsync(context, store);
        }

        var failedContext = database.CreateContext();

        var failedFinalizer = CreateFinalizer(
            failedContext,
            store,
            publicIds);

        await failedContext.DisposeAsync();

        await Assert.ThrowsAnyAsync<Exception>(
            async () =>
            {
                await failedFinalizer.FinalizeAsync(session.Id);
            });

        var pending = await store.GetAsync(session.Id);

        Assert.NotNull(pending);
        Assert.False(pending!.IsFinalized);

        await using var healthyContext =
            database.CreateContext();

        await CreateFinalizer(
                healthyContext,
                store,
                publicIds)
            .FinalizeAsync(session.Id);

        await VerifyAsync(
            healthyContext,
            store,
            session,
            cancelled: false,
            expectedRatingChange: 16);
    }

    [PostgresRedisFact]
    public async Task Recovery_concurrent_finalization_and_discard_preserve_result()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var redis =
            await RedisTestDatabase.CreateAsync();

        using var factory = new TestWebApplicationFactory(
            database,
            RedisTestDatabase.ConnectionString);

        using var scope = factory.Services.CreateScope();

        var publicIds = scope.ServiceProvider
            .GetRequiredService<IPublicIdService>();

        var store = CreateStore(redis);

        BattleSession session;

        await using (var context = database.CreateContext())
        {
            session = await PrepareAsync(context, store);
        }

        async Task FinalizeOnceAsync()
        {
            await using var context =
                database.CreateContext();

            await CreateFinalizer(
                    context,
                    store,
                    publicIds)
                .FinalizeAsync(session.Id);
        }

        var discard = store.TryDiscardStaleSessionAsync(
            session);

        await Task.WhenAll(
            FinalizeOnceAsync(),
            FinalizeOnceAsync(),
            discard)
            .WaitAsync(TimeSpan.FromSeconds(30));

        Assert.False(await discard);

        for (var i = 0; i < 3; i++)
        {
            await FinalizeOnceAsync();
        }

        await using var verificationContext =
            database.CreateContext();

        await VerifyAsync(
            verificationContext,
            store,
            session,
            cancelled: false,
            expectedRatingChange: 16);
    }

}