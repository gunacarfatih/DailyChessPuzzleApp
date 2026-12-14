using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Services.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class BattleRatingQuotaTests
{
    private static readonly DateOnly Day =
        new(2026, 12, 14);

    private static BattleRatingQuotaService CreateService(
        ApplicationDbContext context)
    {
        return new BattleRatingQuotaService(
            context,
            Options.Create(new BattleSettings()));
    }

    private static async Task<int[]> SeedUsersAsync(
        ApplicationDbContext context)
    {
        var users = Enumerable.Range(1, 3)
            .Select(i => new User
            {
                Username = $"battle-user-{i}",
                FirstName = "Battle",
                LastName = $"Player{i}",
                Email = $"battle-user-{i}@example.test",
                PasswordHash = "test-password-hash",
                EmailVerified = true,
                CreatedAtUtc = DateTime.UtcNow
            })
            .ToArray();

        context.Users.AddRange(users);
        await context.SaveChangesAsync();

        return users.Select(x => x.Id).ToArray();
    }

    private static BattleMatch Match(
        int first,
        int second,
        BattleMatchStatus status = BattleMatchStatus.Completed,
        BattleMatchType type = BattleMatchType.RankedFriendly,
        int duration = 180,
        DateOnly? day = null)
    {
        var ratingDay = day ?? Day;

        var created = ratingDay.ToDateTime(
            new TimeOnly(10, 0),
            DateTimeKind.Utc);

        var terminal = status is
            BattleMatchStatus.Completed or
            BattleMatchStatus.Cancelled;

        return new BattleMatch
        {
            Id = Guid.NewGuid(),
            PlayerAId = first,
            PlayerBId = second,
            Type = type,
            Status = status,
            DurationSeconds = duration,
            RatingDay = ratingDay,
            CreatedAtUtc = created,
            StartedAtUtc = status == BattleMatchStatus.Waiting
                ? null : created,
            CompletedAtUtc = terminal
                ? created.AddSeconds(duration) : null,
            CompletionReason = status switch
            {
                BattleMatchStatus.Completed =>
                    BattleCompletionReason.TimeExpired,

                BattleMatchStatus.Cancelled =>
                    BattleCompletionReason.ServerFailure,

                _ => null
            },
            WinnerUserId = status == BattleMatchStatus.Completed
                ? first : null,
            IsRatingApplied =
                status == BattleMatchStatus.Completed &&
                type != BattleMatchType.Friendly
        };
    }

    [PostgresFact]
    public async Task New_pair_has_three_available_matches()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var quota = await CreateService(context)
            .GetAsync(users[0], users[1], Day);

        Assert.Equal(3, quota.RemainingMatches);
    }

    [PostgresFact]
    public async Task Completed_matches_consume_quota()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        context.BattleMatches.Add(
            Match(users[0], users[1]));

        await context.SaveChangesAsync();

        var quota = await CreateService(context)
            .GetAsync(users[0], users[1], Day);

        Assert.Equal(2, quota.RemainingMatches);
    }

    [PostgresFact]
    public async Task Three_completed_matches_exhaust_quota()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        for (var i = 0; i < 3; i++)
        {
            context.BattleMatches.Add(
                Match(users[0], users[1]));
        }

        await context.SaveChangesAsync();

        var quota = await CreateService(context)
            .GetAsync(users[0], users[1], Day);

        Assert.Equal(0, quota.RemainingMatches);
    }

    [PostgresFact]
    public async Task Reversing_players_does_not_reset_quota()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        context.BattleMatches.AddRange(
            Match(users[0], users[1]),
            Match(users[1], users[0]));

        await context.SaveChangesAsync();

        var service = CreateService(context);

        var first = await service.GetAsync(
            users[0], users[1], Day);

        var second = await service.GetAsync(
            users[1], users[0], Day);

        Assert.Equal(1, first.RemainingMatches);
        Assert.Equal(
            first.RemainingMatches,
            second.RemainingMatches);
    }

    [PostgresFact]
    public async Task Both_durations_share_same_quota()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        context.BattleMatches.AddRange(
            Match(users[0], users[1], duration: 180),
            Match(users[0], users[1], duration: 300),
            Match(users[1], users[0], duration: 300));

        await context.SaveChangesAsync();

        var quota = await CreateService(context)
            .GetAsync(users[0], users[1], Day);

        Assert.Equal(0, quota.RemainingMatches);
    }

    [PostgresFact]
    public async Task Cancelled_matches_do_not_consume_quota()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        for (var i = 0; i < 5; i++)
        {
            context.BattleMatches.Add(
                Match(
                    users[0], users[1],
                    BattleMatchStatus.Cancelled));
        }

        await context.SaveChangesAsync();

        var quota = await CreateService(context)
            .GetAsync(users[0], users[1], Day);

        Assert.Equal(3, quota.RemainingMatches);
    }

    [PostgresFact]
    public async Task Friendly_unranked_matches_do_not_consume_quota()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        for (var i = 0; i < 5; i++)
        {
            context.BattleMatches.Add(
                Match(
                    users[0], users[1],
                    type: BattleMatchType.Friendly));
        }

        await context.SaveChangesAsync();

        var quota = await CreateService(context)
            .GetAsync(users[0], users[1], Day);

        Assert.Equal(3, quota.RemainingMatches);
    }

    [PostgresFact]
    public async Task Random_ranked_matches_do_not_consume_friend_quota()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        context.BattleMatches.Add(
            Match(
                users[0], users[1],
                type: BattleMatchType.Ranked));

        await context.SaveChangesAsync();

        var quota = await CreateService(context)
            .GetAsync(users[0], users[1], Day);

        Assert.Equal(3, quota.RemainingMatches);
    }

    [PostgresFact]
    public async Task Waiting_matches_reserve_quota()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        context.BattleMatches.Add(
            Match(
                users[0], users[1],
                BattleMatchStatus.Waiting));

        await context.SaveChangesAsync();

        var quota = await CreateService(context)
            .GetAsync(users[0], users[1], Day);

        Assert.Equal(2, quota.RemainingMatches);
    }

    [PostgresFact]
    public async Task Active_matches_reserve_quota()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        context.BattleMatches.Add(
            Match(
                users[0], users[1],
                BattleMatchStatus.Active));

        await context.SaveChangesAsync();

        var quota = await CreateService(context)
            .GetAsync(users[0], users[1], Day);

        Assert.Equal(2, quota.RemainingMatches);
    }

    [PostgresFact]
    public async Task Cancelled_reservation_restores_quota()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var match = Match(
            users[0], users[1],
            BattleMatchStatus.Waiting);

        context.BattleMatches.Add(match);
        await context.SaveChangesAsync();

        var service = CreateService(context);

        Assert.Equal(2,
            (await service.GetAsync(
                users[0], users[1], Day)).RemainingMatches);

        match.Status = BattleMatchStatus.Cancelled;
        match.CompletionReason =
            BattleCompletionReason.ServerFailure;

        match.CompletedAtUtc =
            match.CreatedAtUtc.AddSeconds(60);

        match.Version++;

        await context.SaveChangesAsync();

        Assert.Equal(3,
            (await service.GetAsync(
                users[0], users[1], Day)).RemainingMatches);
    }

    [PostgresFact]
    public async Task Previous_day_matches_do_not_consume_today_quota()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        for (var i = 0; i < 3; i++)
        {
            context.BattleMatches.Add(
                Match(
                    users[0], users[1],
                    day: Day.AddDays(-1)));
        }

        await context.SaveChangesAsync();

        var quota = await CreateService(context)
            .GetAsync(users[0], users[1], Day);

        Assert.Equal(3, quota.RemainingMatches);
    }

    [PostgresFact]
    public async Task Quota_is_independent_for_each_player_pair()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        for (var i = 0; i < 3; i++)
        {
            context.BattleMatches.Add(
                Match(users[0], users[1]));
        }

        await context.SaveChangesAsync();

        var service = CreateService(context);

        Assert.Equal(0,
            (await service.GetAsync(
                users[0], users[1], Day)).RemainingMatches);

        Assert.Equal(3,
            (await service.GetAsync(
                users[0], users[2], Day)).RemainingMatches);
    }

    [PostgresFact]
    public async Task Existing_reservation_can_be_excluded()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var reservation = Match(
            users[0], users[1],
            BattleMatchStatus.Waiting);

        context.BattleMatches.AddRange(
            Match(users[0], users[1]),
            Match(users[0], users[1]),
            reservation);

        await context.SaveChangesAsync();

        var service = CreateService(context);

        Assert.Equal(0,
            (await service.GetAsync(
                users[0], users[1], Day)).RemainingMatches);

        Assert.Equal(1,
            (await service.GetAsync(
                users[0], users[1], Day,
                reservation.Id)).RemainingMatches);
    }

    [PostgresFact]
    public async Task Quota_never_becomes_negative()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        for (var i = 0; i < 5; i++)
        {
            context.BattleMatches.Add(
                Match(users[0], users[1]));
        }

        await context.SaveChangesAsync();

        var quota = await CreateService(context)
            .GetAsync(users[0], users[1], Day);

        Assert.Equal(0, quota.RemainingMatches);
    }

    [PostgresFact]
    public async Task Quota_enforcement_requires_transaction()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        await Assert.ThrowsAsync<InvalidOperationException>(
            () => CreateService(context)
                .EnsureAvailableAsync(
                    users[0], users[1], Day));
    }

    [PostgresFact]
    public async Task Exhausted_quota_rejects_ranked_friend_match()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        for (var i = 0; i < 3; i++)
        {
            context.BattleMatches.Add(
                Match(users[0], users[1]));
        }

        await context.SaveChangesAsync();

        await using var transaction =
            await context.Database.BeginTransactionAsync();

        var locks = new SocialTransactionLocks(context);

        await locks.LockUsersAsync(
            users[0], users[1], CancellationToken.None);

        var exception = await Assert.ThrowsAsync<AppException>(
            () => CreateService(context)
                .EnsureAvailableAsync(
                    users[0], users[1], Day));

        Assert.Equal(
            "BATTLE_FRIENDLY_RATING_LIMIT_REACHED",
            exception.ErrorCode);

        await transaction.RollbackAsync();
    }

    [PostgresFact]
    public async Task Concurrent_reservations_cannot_exceed_daily_limit()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        int[] users;

        await using (var context = database.CreateContext())
        {
            users = await SeedUsersAsync(context);

            context.BattleMatches.AddRange(
                Match(users[0], users[1]),
                Match(users[0], users[1]));

            await context.SaveChangesAsync();
        }

        async Task<bool> ReserveAsync(
            int first, int second)
        {
            await using var context =
                database.CreateContext();

            await using var transaction =
                await context.Database.BeginTransactionAsync();

            var locks = new SocialTransactionLocks(context);

            await locks.LockUsersAsync(
                first, second, CancellationToken.None);

            try
            {
                await CreateService(context)
                    .EnsureAvailableAsync(
                        first, second, Day);

                context.BattleMatches.Add(
                    Match(
                        first, second,
                        BattleMatchStatus.Waiting));

                await context.SaveChangesAsync();
                await transaction.CommitAsync();

                return true;
            }
            catch (AppException exception)
                when (exception.ErrorCode ==
                    "BATTLE_FRIENDLY_RATING_LIMIT_REACHED")
            {
                await transaction.RollbackAsync();
                return false;
            }
        }

        var results = await Task.WhenAll(
            ReserveAsync(users[0], users[1]),
            ReserveAsync(users[1], users[0]))
            .WaitAsync(TimeSpan.FromSeconds(30));

        Assert.Single(results, x => x);
        Assert.Single(results, x => !x);

        await using var verification =
            database.CreateContext();

        var quota = await CreateService(verification)
            .GetAsync(users[0], users[1], Day);

        Assert.Equal(0, quota.RemainingMatches);
        Assert.Equal(3,
            await verification.BattleMatches.CountAsync());
    }
}