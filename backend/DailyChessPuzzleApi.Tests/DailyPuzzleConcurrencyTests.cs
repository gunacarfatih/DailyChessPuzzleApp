using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.Extensions.Logging.Abstractions;
using Npgsql;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class DailyPuzzleConcurrencyTests
{
    private static readonly DateOnly TargetDate =
        new(2030, 1, 15);

    [PostgresFact]
    public async Task Migration_prevents_reusing_daily_puzzle()
    {
        await using var db =
            await PostgresTestDatabase.CreateMigratedAsync();

        var ids = await SeedAsync(db, 1);

        await InsertAssignmentAsync(
            db,
            ids[0],
            TargetDate,
            PuzzleAudience.Guest);

        await using var context = db.CreateContext();

        context.DailyPuzzles.Add(new DailyPuzzle
        {
            PuzzleId = ids[0],
            PuzzleDate = TargetDate.AddDays(1),
            Audience = PuzzleAudience.Registered
        });

        var exception =
            await Assert.ThrowsAsync<DbUpdateException>(
                () => context.SaveChangesAsync());

        var postgres =
            Assert.IsType<PostgresException>(
                exception.InnerException);

        Assert.Equal(
            PostgresErrorCodes.UniqueViolation,
            postgres.SqlState);

        Assert.Equal(
            "IX_DailyPuzzles_PuzzleId",
            postgres.ConstraintName);

        await using var verification = db.CreateContext();

        Assert.Single(
            await verification.DailyPuzzles.ToListAsync());
    }

    [PostgresFact]
    public async Task Same_date_and_audience_cannot_be_assigned_twice()
    {
        await using var db =
            await PostgresTestDatabase.CreateAsync();

        var ids = await SeedAsync(db, 2);

        await InsertAssignmentAsync(
            db,
            ids[0],
            TargetDate,
            PuzzleAudience.Guest);

        await using var context = db.CreateContext();

        context.DailyPuzzles.Add(new DailyPuzzle
        {
            PuzzleId = ids[1],
            PuzzleDate = TargetDate,
            Audience = PuzzleAudience.Guest
        });

        var exception =
            await Assert.ThrowsAsync<DbUpdateException>(
                () => context.SaveChangesAsync());

        var postgres =
            Assert.IsType<PostgresException>(
                exception.InnerException);

        Assert.Equal(
            PostgresErrorCodes.UniqueViolation,
            postgres.SqlState);

        Assert.Equal(
            "IX_DailyPuzzles_PuzzleDate_Audience",
            postgres.ConstraintName);
    }

    [PostgresFact]
    public async Task Puzzle_collision_retries_with_another_candidate()
    {
        await using var db =
            await PostgresTestDatabase.CreateAsync();

        await SeedAsync(db, 4);

        var interceptedAttempts = 0;
        int? conflictingPuzzleId = null;

        var interceptor = new AssignmentInterceptor(
            async (assignment, cancellationToken) =>
            {
                if (assignment.Audience != PuzzleAudience.Guest)
                    return;

                interceptedAttempts++;

                if (interceptedAttempts != 1)
                    return;

                conflictingPuzzleId = assignment.PuzzleId;

                await InsertAssignmentAsync(
                    db,
                    assignment.PuzzleId,
                    TargetDate.AddDays(-1),
                    PuzzleAudience.Registered,
                    cancellationToken);
            });

        await using var context =
            db.CreateContext(interceptor);

        var service = CreateService(context);

        await service.AssignDailyPuzzleAsync(TargetDate);

        var assignments = await context.DailyPuzzles
            .AsNoTracking()
            .ToListAsync();

        var current = assignments
            .Where(x => x.PuzzleDate == TargetDate)
            .ToList();

        Assert.Equal(2, interceptedAttempts);
        Assert.NotNull(conflictingPuzzleId);
        Assert.Equal(3, assignments.Count);
        Assert.Equal(2, current.Count);

        Assert.DoesNotContain(
            current,
            x => x.PuzzleId == conflictingPuzzleId!.Value);

        Assert.Equal(
            assignments.Count,
            assignments.Select(x => x.PuzzleId)
                .Distinct().Count());

        Assert.DoesNotContain(
            context.ChangeTracker.Entries<DailyPuzzle>(),
            x => x.State == EntityState.Added);
    }

    [PostgresFact]
    public async Task Concurrent_audience_assignment_is_preserved()
    {
        await using var db =
            await PostgresTestDatabase.CreateAsync();

        var ids = await SeedAsync(db, 4);

        var intercepted = false;
        int? winnerPuzzleId = null;

        var interceptor = new AssignmentInterceptor(
            async (assignment, cancellationToken) =>
            {
                if (intercepted ||
                    assignment.Audience != PuzzleAudience.Guest)
                {
                    return;
                }

                intercepted = true;

                winnerPuzzleId = ids.First(
                    id => id != assignment.PuzzleId);

                await InsertAssignmentAsync(
                    db,
                    winnerPuzzleId.Value,
                    TargetDate,
                    PuzzleAudience.Guest,
                    cancellationToken);
            });

        await using var context =
            db.CreateContext(interceptor);

        var service = CreateService(context);

        await service.AssignDailyPuzzleAsync(TargetDate);

        var assignments = await context.DailyPuzzles
            .AsNoTracking()
            .Where(x => x.PuzzleDate == TargetDate)
            .ToListAsync();

        Assert.True(intercepted);
        Assert.Equal(2, assignments.Count);

        var guest = Assert.Single(
            assignments.Where(
                x => x.Audience == PuzzleAudience.Guest));

        Assert.Equal(
            winnerPuzzleId!.Value,
            guest.PuzzleId);

        Assert.Equal(
            2,
            assignments.Select(x => x.PuzzleId)
                .Distinct().Count());
    }

    [PostgresFact]
    public async Task Repeated_collisions_stop_after_eight_attempts()
    {
        await using var db =
            await PostgresTestDatabase.CreateAsync();

        await SeedAsync(db, 9);

        var attempts = 0;

        var interceptor = new AssignmentInterceptor(
            async (assignment, cancellationToken) =>
            {
                attempts++;

                await InsertAssignmentAsync(
                    db,
                    assignment.PuzzleId,
                    TargetDate.AddDays(-attempts),
                    PuzzleAudience.Guest,
                    cancellationToken);
            });

        await using var context =
            db.CreateContext(interceptor);

        var service = CreateService(context);

        var exception =
            await Assert.ThrowsAsync<InvalidOperationException>(
                () => service.AssignDailyPuzzleAsync(
                    TargetDate));

        Assert.Equal(
            "Daily puzzle assignment retry limit reached.",
            exception.Message);

        Assert.Equal(8, attempts);
        Assert.IsType<DbUpdateException>(
            exception.InnerException);

        var assignments = await context.DailyPuzzles
            .AsNoTracking()
            .ToListAsync();

        Assert.Equal(8, assignments.Count);

        Assert.DoesNotContain(
            assignments,
            x => x.PuzzleDate == TargetDate);

        Assert.DoesNotContain(
            context.ChangeTracker.Entries<DailyPuzzle>(),
            x => x.State == EntityState.Added);
    }

    [PostgresFact]
    public async Task Cancelled_assignment_creates_no_records()
    {
        await using var db =
            await PostgresTestDatabase.CreateAsync();

        await SeedAsync(db, 3);

        await using var context = db.CreateContext();

        var service = CreateService(context);

        using var cancellation =
            new CancellationTokenSource();

        cancellation.Cancel();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => service.AssignDailyPuzzleAsync(
                TargetDate,
                cancellation.Token));

        Assert.Empty(
            await context.DailyPuzzles.ToListAsync());
    }

    [PostgresFact]
    public async Task Parallel_requests_create_only_two_daily_assignments()
    {
        await using var db =
            await PostgresTestDatabase.CreateAsync();

        var ids = await SeedAsync(db, 20, includeInactive: true);

        await using var firstContext = db.CreateContext();
        await using var secondContext = db.CreateContext();

        var firstService = CreateService(firstContext);
        var secondService = CreateService(secondContext);

        using var cancellation =
            new CancellationTokenSource(
                TimeSpan.FromSeconds(30));

        await Task.WhenAll(
            firstService.AssignDailyPuzzleAsync(
                TargetDate,
                cancellation.Token),
            secondService.AssignDailyPuzzleAsync(
                TargetDate,
                cancellation.Token));

        await using var context = db.CreateContext();

        var assignments = await context.DailyPuzzles
            .AsNoTracking()
            .Where(x => x.PuzzleDate == TargetDate)
            .ToListAsync();

        Assert.Equal(2, assignments.Count);

        Assert.Equal(
            2,
            assignments.Select(x => x.PuzzleId)
                .Distinct().Count());

        Assert.Equal(
            2,
            assignments.Select(x => x.Audience)
                .Distinct().Count());

        Assert.DoesNotContain(
            assignments,
            x => x.PuzzleId == ids[^1]);
    }

    [PostgresFact]
    public async Task Unexpected_database_errors_are_not_retried()
    {
        await using var db =
            await PostgresTestDatabase.CreateAsync();

        await SeedAsync(db, 4);

        var attempts = 0;

        var interceptor = new AssignmentInterceptor(
            async (assignment, cancellationToken) =>
            {
                attempts++;

                await using var otherContext =
                    db.CreateContext();

                await otherContext.Puzzles
                    .Where(p => p.Id == assignment.PuzzleId)
                    .ExecuteDeleteAsync(cancellationToken);
            });

        await using var context =
            db.CreateContext(interceptor);

        var service = CreateService(context);

        var exception =
            await Assert.ThrowsAsync<DbUpdateException>(
                () => service.AssignDailyPuzzleAsync(
                    TargetDate));

        var postgres =
            Assert.IsType<PostgresException>(
                exception.InnerException);

        Assert.Equal(
            PostgresErrorCodes.ForeignKeyViolation,
            postgres.SqlState);

        Assert.Equal(1, attempts);

        await using var verification = db.CreateContext();

        Assert.Empty(
            await verification.DailyPuzzles.ToListAsync());
    }

    private static DailyPuzzleService CreateService(
        ApplicationDbContext context)
    {
        return new DailyPuzzleService(
            context,
            NullLogger<DailyPuzzleService>.Instance);
    }

    private static async Task<int[]> SeedAsync(
        PostgresTestDatabase db,
        int count,
        bool includeInactive = false)
    {
        await using var context = db.CreateContext();

        var puzzles = Enumerable.Range(1, count)
            .Select(i => new Puzzle
            {
                LichessPuzzleId = $"concurrency-{i}",
                Fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
                Moves = "e2e4 e7e5",
                Rating = 1200,
                Popularity = 100,
                Themes = "opening",
                IsActive = !includeInactive || i != count
            })
            .ToArray();

        context.Puzzles.AddRange(puzzles);

        await context.SaveChangesAsync();

        return puzzles.Select(x => x.Id).ToArray();
    }

    private static async Task InsertAssignmentAsync(
        PostgresTestDatabase db,
        int puzzleId,
        DateOnly date,
        PuzzleAudience audience,
        CancellationToken cancellationToken = default)
    {
        await using var context = db.CreateContext();

        context.DailyPuzzles.Add(new DailyPuzzle
        {
            PuzzleId = puzzleId,
            PuzzleDate = date,
            Audience = audience
        });

        await context.SaveChangesAsync(cancellationToken);
    }

    private sealed class AssignmentInterceptor(
        Func<DailyPuzzle, CancellationToken, Task> onAssignment)
        : SaveChangesInterceptor
    {
        public override async ValueTask<InterceptionResult<int>>
            SavingChangesAsync(
                DbContextEventData eventData,
                InterceptionResult<int> result,
                CancellationToken cancellationToken = default)
        {
            if (eventData.Context is not null)
            {
                var assignment = eventData.Context
                    .ChangeTracker
                    .Entries<DailyPuzzle>()
                    .Where(x => x.State == EntityState.Added)
                    .Select(x => x.Entity)
                    .SingleOrDefault();

                if (assignment is not null)
                {
                    await onAssignment(
                        assignment,
                        cancellationToken);
                }
            }

            return result;
        }
    }
}
