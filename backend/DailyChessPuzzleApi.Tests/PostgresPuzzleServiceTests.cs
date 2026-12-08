using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Services;
using DailyChessPuzzleApi.Services.Interfaces;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Logging.Abstractions;
using Npgsql;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class PostgresPuzzleServiceTests
{
    [PostgresRedisFact]
    public async Task Guest_reset_is_owner_scoped_and_duplicate_requests_cannot_reset_the_next_session()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        await database.SeedDailyPuzzleAsync(PuzzleAudience.Guest);
        await using var context = database.CreateContext();
        var service = CreateService(context);
        var initial = await service.StartSessionAsync(null, "guest-reset");
        var id = initial.SessionId!.Value;
        await service.UseHintAsync(id, null, "guest-reset", expectedMoveIndex: 1);
        await service.SubmitMoveAsync(new PuzzleMoveRequest { SessionId = id, ClientId = "guest-reset", Uci = "a2a3" }, null);
        var denied = await Assert.ThrowsAsync<AppException>(() => service.ResetDailyAsync(id, null, "other"));
        Assert.Equal("SESSION_NOT_FOUND", denied.ErrorCode);
        Assert.Equal(id, (await service.GetTodayAsync(null, "guest-reset"))!.ResettableSessionId);

        await using var secondContext = database.CreateContext();
        await Task.WhenAll(service.ResetDailyAsync(id, null, "guest-reset"),
            CreateService(secondContext).ResetDailyAsync(id, null, "guest-reset"));
        var fresh = await service.StartSessionAsync(null, "guest-reset");
        Assert.NotEqual(id, fresh.SessionId);
        Assert.Equal(1, fresh.CurrentMoveIndex);
        Assert.False(fresh.UsedHint);
        Assert.Equal(0, fresh.WrongMoves);

        await service.ResetDailyAsync(id, null, "guest-reset");
        var late = await Assert.ThrowsAsync<AppException>(() => service.UseHintAsync(id, null, "guest-reset", expectedMoveIndex: 1));
        Assert.Equal("SESSION_NOT_FOUND", late.ErrorCode);
        Assert.Equal(fresh.SessionId, (await service.StartSessionAsync(null, "guest-reset")).SessionId);
        Assert.False(await context.PuzzleAttempts.AnyAsync());
    }

    [PostgresFact]
    public async Task Guest_session_resumes_counts_wrong_moves_and_finalizes_once()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await database.SeedDailyPuzzleAsync(
            PuzzleAudience.Guest);

        await using var context = database.CreateContext();

        var service = CreateService(context);

        var firstStart =
            await service.StartSessionAsync(null, "guest-test");

        var resumedStart =
            await service.StartSessionAsync(null, "guest-test");

        Assert.Equal(
            firstStart.SessionId,
            resumedStart.SessionId);

        var wrongMove = await service.SubmitMoveAsync(
            new PuzzleMoveRequest
            {
                SessionId = firstStart.SessionId,
                ClientId = "guest-test",
                Uci = "d2d4"
            },
            userId: null);

        Assert.Equal(1, wrongMove.WrongMoves);
        Assert.False(wrongMove.IsCompleted);

        var hint = await service.UseHintAsync(
            firstStart.SessionId!.Value,
            userId: null,
            clientId: "guest-test", expectedMoveIndex: 1);

        Assert.True(hint.UsedHint);
        Assert.Equal("e7", hint.HintSquare);

        var completed = await service.SubmitMoveAsync(
            new PuzzleMoveRequest
            {
                SessionId = firstStart.SessionId,
                ClientId = "guest-test",
                Uci = "e7e5"
            },
            userId: null);

        Assert.True(completed.IsCompleted);
        Assert.InRange(completed.Score!.Value, 100m, 1000m);

        var replayedCompletion = await service.SubmitMoveAsync(
            new PuzzleMoveRequest
            {
                SessionId = firstStart.SessionId,
                ClientId = "guest-test",
                Uci = "e7e5"
            },
            userId: null);

        Assert.Equal(
            completed.Score,
            replayedCompletion.Score);

        Assert.Equal(
            1,
            await context.PuzzleAttempts.CountAsync());
    }

    [PostgresFact]
    public async Task Registered_completion_creates_score_outbox_and_bonus_assignment()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var today = DateOnly.FromDateTime(DateTime.UtcNow);

        var user = new User
        {
            Username = "integration-user",
            FirstName = "Integration",
            LastName = "Test",
            Email = "integration@example.test",
            EmailVerified = true,
            CreatedAtUtc = DateTime.UtcNow
        };

        var dailyPuzzle =
            CreatePuzzle("daily-registered", rating: 1200);

        var bonusPuzzle =
            CreatePuzzle("bonus-candidate", rating: 2600);

        await using (var seedContext = database.CreateContext())
        {
            seedContext.Users.Add(user);

            seedContext.Puzzles.AddRange(
                dailyPuzzle,
                bonusPuzzle);

            seedContext.DailyPuzzles.Add(new DailyPuzzle
            {
                Puzzle = dailyPuzzle,
                PuzzleDate = today,
                Audience = PuzzleAudience.Registered
            });

            await seedContext.SaveChangesAsync();
        }

        await using var context = database.CreateContext();

        var service = CreateService(context);

        var session =
            await service.StartSessionAsync(user.Id, null);

        var result = await service.SubmitMoveAsync(
            new PuzzleMoveRequest
            {
                SessionId = session.SessionId,
                Uci = "e7e5"
            },
            user.Id);

        Assert.True(result.IsCompleted);
        Assert.NotNull(result.Score);

        Assert.Equal(
            1,
            await context.PuzzleAttempts.CountAsync());

        Assert.Equal(
            1,
            await context.LeaderboardCacheOutboxes.CountAsync());

        Assert.Equal(
            4,
            await context.LeaderboardCacheOutboxDeliveries.CountAsync());

        Assert.Equal(
            1,
            await context.BonusPuzzleAssignments.CountAsync());
    }

    [PostgresFact]
    public async Task Concurrent_registered_session_starts_create_only_one_session()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await database.SeedDailyPuzzleAsync(
            PuzzleAudience.Registered);

        var user = new User
        {
            Username = "concurrent-user",
            FirstName = "Concurrent",
            LastName = "Test",
            Email = "concurrent@example.test",
            EmailVerified = true,
            CreatedAtUtc = DateTime.UtcNow
        };

        await using (var seedContext = database.CreateContext())
        {
            seedContext.Users.Add(user);
            await seedContext.SaveChangesAsync();
        }

        await using var firstContext =
            database.CreateContext();

        await using var secondContext =
            database.CreateContext();

        var firstService = CreateService(firstContext);
        var secondService = CreateService(secondContext);

        var startGate = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);

        var firstTask = Task.Run(async () =>
        {
            await startGate.Task;

            return await firstService.StartSessionAsync(
                user.Id,
                null);
        });

        var secondTask = Task.Run(async () =>
        {
            await startGate.Task;

            return await secondService.StartSessionAsync(
                user.Id,
                null);
        });

        startGate.SetResult(true);

        var results = await Task
            .WhenAll(firstTask, secondTask)
            .WaitAsync(TimeSpan.FromSeconds(30));

        Assert.NotNull(results[0].SessionId);
        Assert.NotNull(results[1].SessionId);

        Assert.Equal(
            results[0].SessionId,
            results[1].SessionId);

        await using var verificationContext =
            database.CreateContext();

        var sessions = await verificationContext
            .PuzzleGameSessions
            .AsNoTracking()
            .Where(x => x.UserId == user.Id)
            .ToListAsync();

        var session = Assert.Single(sessions);

        Assert.Equal(
            results[0].SessionId!.Value,
            session.Id);

        Assert.Equal(
            0,
            await verificationContext.PuzzleAttempts.CountAsync());

        Assert.Equal(
            0,
            await verificationContext.LeaderboardCacheOutboxes.CountAsync());

        Assert.Equal(
            0,
            await verificationContext.LeaderboardCacheOutboxDeliveries.CountAsync());

        Assert.Equal(
            0,
            await verificationContext.BonusPuzzleAssignments.CountAsync());
    }

    [PostgresFact]
    public async Task Concurrent_registered_completions_create_only_one_attempt()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var today = DateOnly.FromDateTime(DateTime.UtcNow);

        var user = new User
        {
            Username = "concurrent-completion-user",
            FirstName = "Concurrent",
            LastName = "Completion",
            Email = "completion@example.test",
            EmailVerified = true,
            CreatedAtUtc = DateTime.UtcNow
        };

        var dailyPuzzle =
            CreatePuzzle("concurrent-daily", rating: 1200);

        var bonusPuzzle =
            CreatePuzzle("concurrent-bonus", rating: 2600);

        await using (var seedContext = database.CreateContext())
        {
            seedContext.Users.Add(user);

            seedContext.Puzzles.AddRange(
                dailyPuzzle,
                bonusPuzzle);

            seedContext.DailyPuzzles.Add(new DailyPuzzle
            {
                Puzzle = dailyPuzzle,
                PuzzleDate = today,
                Audience = PuzzleAudience.Registered
            });

            await seedContext.SaveChangesAsync();
        }

        int sessionId;

        await using (var startContext = database.CreateContext())
        {
            var startService = CreateService(startContext);

            var session = await startService.StartSessionAsync(
                user.Id,
                null);

            Assert.NotNull(session.SessionId);

            sessionId = session.SessionId!.Value;
        }

        await using var firstContext =
            database.CreateContext();

        await using var secondContext =
            database.CreateContext();

        var firstService = CreateService(firstContext);
        var secondService = CreateService(secondContext);

        var startGate = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);

        var firstTask = Task.Run(async () =>
        {
            await startGate.Task;

            return await firstService.SubmitMoveAsync(
                new PuzzleMoveRequest
                {
                    SessionId = sessionId,
                    Uci = "e7e5"
                },
                user.Id);
        });

        var secondTask = Task.Run(async () =>
        {
            await startGate.Task;

            return await secondService.SubmitMoveAsync(
                new PuzzleMoveRequest
                {
                    SessionId = sessionId,
                    Uci = "e7e5"
                },
                user.Id);
        });

        startGate.SetResult(true);

        var results = await Task
            .WhenAll(firstTask, secondTask)
            .WaitAsync(TimeSpan.FromSeconds(30));

        Assert.All(results, result =>
        {
            Assert.True(result.IsCompleted);
            Assert.NotNull(result.Score);
        });

        Assert.Equal(
            results[0].Score,
            results[1].Score);

        await using var verificationContext =
            database.CreateContext();

        Assert.Equal(
            1,
            await verificationContext.PuzzleAttempts.CountAsync());

        Assert.Equal(
            1,
            await verificationContext.LeaderboardCacheOutboxes.CountAsync());

        Assert.Equal(
            4,
            await verificationContext.LeaderboardCacheOutboxDeliveries.CountAsync());

        Assert.Equal(
            1,
            await verificationContext.BonusPuzzleAssignments.CountAsync());

        Assert.Equal(
            1,
            await verificationContext.PuzzleGameSessions.CountAsync());

        var progress = Assert.Single(
            await verificationContext.ProfileProgress
                .AsNoTracking()
                .ToListAsync());

        Assert.Equal(user.Id, progress.UserId);
        Assert.Equal("daily", progress.Kind);
        Assert.Equal(175, progress.Xp);
        var streak = await verificationContext.UserStreaks.SingleAsync();
        Assert.Equal(user.Id, streak.UserId);
        Assert.Equal(1, streak.CurrentStreak);
        Assert.Equal(1, streak.BestStreak);
        Assert.Equal(progress.PlayedOn, streak.LastSolvedOn);
        Assert.Null(streak.SevenDayRewardedAtUtc);
        Assert.Null(streak.ThirtyDayRewardedAtUtc);

        var attempt = await verificationContext.PuzzleAttempts
            .AsNoTracking()
            .SingleAsync();

        Assert.Equal(attempt.Id, progress.PuzzleAttemptId);

        var achievements = await verificationContext.UserAchievements
            .AsNoTracking()
            .OrderBy(x => x.AchievementId)
            .ToListAsync();

        Assert.Equal(
            new[] { "first_solve", "perfect_1" },
            achievements.Select(x => x.AchievementId).ToArray());

        Assert.All(achievements, achievement =>
        {
            Assert.Equal(user.Id, achievement.UserId);

            Assert.Equal(
                progress.CreatedAtUtc,
                achievement.UnlockedAtUtc);
        });
    }

    [PostgresFact]
    public async Task Concurrent_correct_moves_do_not_penalize_duplicate_request()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId = await SeedConcurrencyScenarioAsync(
            database,
            "e2e4 e7e5 g1f3 b8c6");

        var sessionId = await StartRegisteredSessionAsync(
            database,
            userId);

        await RunConcurrentlyAsync(
            database,
            service => service.SubmitMoveAsync(
                new PuzzleMoveRequest
                {
                    SessionId = sessionId,
                    Uci = "e7e5",
                    ExpectedMoveIndex = 1
                },
                userId),
            service => service.SubmitMoveAsync(
                new PuzzleMoveRequest
                {
                    SessionId = sessionId,
                    Uci = "e7e5",
                    ExpectedMoveIndex = 1
                },
                userId));

        await using var context = database.CreateContext();

        var session = await context.PuzzleGameSessions
            .AsNoTracking()
            .SingleAsync(x => x.Id == sessionId);

        Assert.False(session.IsCompleted);
        Assert.Equal(1, session.CurrentMoveIndex);
        Assert.Equal(0, session.WrongMoves);
        var live = Assert.IsType<GameSession>(await TestGameSessionStore.Create(context)
            .GetAsync(GameSessionType.Daily, session.Id));
        Assert.Equal(3, live.CurrentMoveIndex);
        Assert.Equal(0, live.WrongMoves);


        Assert.Empty(
            await context.PuzzleAttempts.ToListAsync());

        Assert.Empty(
            await context.LeaderboardCacheOutboxes.ToListAsync());
    }

    [PostgresFact]
    public async Task Concurrent_hint_and_move_preserve_session_state()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId = await SeedConcurrencyScenarioAsync(
            database,
            dailyMoves: "e2e4 e7e5 g1f3 b8c6");

        var sessionId = await StartRegisteredSessionAsync(
            database,
            userId);

        var hintAccepted = false;

        await RunConcurrentlyAsync(
            database,
            async service =>
            {
                try
                {
                    var response = await service.UseHintAsync(
                        sessionId,
                        userId,
                        null, expectedMoveIndex: 1);

                    hintAccepted = true;

                    return response;
                }
                catch (AppException exception)
                    when (exception.ErrorCode is "ANIMATION_IN_PROGRESS" or "INVALID_MOVE_INDEX")
                {
                    return null!;
                }
            },
            service => service.SubmitMoveAsync(
                new PuzzleMoveRequest
                {
                    SessionId = sessionId,
                    Uci = "e7e5",
                    ExpectedMoveIndex = 1
                },
                userId));

        await using var context = database.CreateContext();

        var session = await context.PuzzleGameSessions
            .AsNoTracking()
            .SingleAsync(x => x.Id == sessionId);

        Assert.False(session.UsedHint);
        Assert.False(session.IsCompleted);
        Assert.Equal(1, session.CurrentMoveIndex);
        Assert.Equal(0, session.WrongMoves);
        var live = Assert.IsType<GameSession>(await TestGameSessionStore.Create(context)
            .GetAsync(GameSessionType.Daily, session.Id));
        Assert.Equal(hintAccepted, live.UsedHint);
        Assert.Equal(hintAccepted ? 1 : 0, live.HintCount);
        Assert.True(live.CanUseHint);
        Assert.Equal(3, live.CurrentMoveIndex);
        Assert.Equal(0, live.WrongMoves);

        Assert.Empty(
            await context.PuzzleAttempts.ToListAsync());

        Assert.Empty(
            await context.LeaderboardCacheOutboxes.ToListAsync());
    }

    [PostgresFact]
    public async Task Concurrent_bonus_starts_preserve_single_assignment()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId = await SeedConcurrencyScenarioAsync(
            database);

        await CompleteRegisteredDailyPuzzleAsync(
            database,
            userId);

        var results = await RunConcurrentlyAsync(
            database,
            service => service.StartBonusAsync(userId),
            service => service.StartBonusAsync(userId));

        Assert.True(results.First.IsEligible);
        Assert.True(results.Second.IsEligible);

        await using var context = database.CreateContext();

        var assignment = Assert.Single(
            await context.BonusPuzzleAssignments
                .AsNoTracking()
                .Where(x => x.UserId == userId)
                .ToListAsync());

        Assert.NotNull(assignment.StartedAtUtc);
        Assert.False(assignment.IsCompleted);
        Assert.Null(assignment.PuzzleAttemptId);

        var originalStartedAt = assignment.StartedAtUtc;

        await using (var restartContext = database.CreateContext())
        {
            var service = CreateService(restartContext);

            var restarted = await service.StartBonusAsync(userId);

            Assert.True(restarted.IsEligible);
        }

        var reloadedAssignment =
            await context.BonusPuzzleAssignments
                .AsNoTracking()
                .SingleAsync(x => x.Id == assignment.Id);

        Assert.Equal(
            originalStartedAt,
            reloadedAssignment.StartedAtUtc);

        Assert.Equal(
            1,
            await context.PuzzleAttempts.CountAsync());

        Assert.Equal(
            1,
            await context.LeaderboardCacheOutboxes.CountAsync());

        Assert.Equal(
            4,
            await context.LeaderboardCacheOutboxDeliveries.CountAsync());
    }

    [PostgresFact]
    public async Task Concurrent_bonus_completions_create_only_one_bonus_attempt()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId = await SeedConcurrencyScenarioAsync(
            database);

        await CompleteRegisteredDailyPuzzleAsync(
            database,
            userId);

        await using (var startContext = database.CreateContext())
        {
            var service = CreateService(startContext);

            var bonus = await service.StartBonusAsync(userId);

            Assert.True(bonus.IsEligible);

            var moveResult = await service.SubmitBonusMoveAsync(
                new PuzzleMoveRequest
                {
                    Uci = "e7e5"
                },
                userId);

            Assert.True(moveResult.IsSolved);
            Assert.False(moveResult.IsCompleted);
        }

        var results = await RunConcurrentlyAsync(
            database,
            service => service.SubmitBonusAsync(userId),
            service => service.SubmitBonusAsync(userId));

        Assert.True(results.First.IsCompleted);
        Assert.True(results.Second.IsCompleted);

        Assert.Equal(
            results.First.Score,
            results.Second.Score);

        Assert.Equal(
            results.First.Seconds,
            results.Second.Seconds);

        await using var context = database.CreateContext();

        var assignment = Assert.Single(
            await context.BonusPuzzleAssignments
                .AsNoTracking()
                .Where(x => x.UserId == userId)
                .ToListAsync());

        Assert.True(assignment.IsCompleted);
        Assert.NotNull(assignment.PuzzleAttemptId);

        var attempts = await context.PuzzleAttempts
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToListAsync();

        Assert.Equal(2, attempts.Count);

        var bonusAttempt = Assert.Single(
            attempts,
            x => x.Id == assignment.PuzzleAttemptId);

        Assert.Equal(
            results.First.Score,
            bonusAttempt.Score);

        Assert.Equal(
            assignment.PuzzleId,
            bonusAttempt.PuzzleId);

        Assert.Equal(
            2,
            await context.LeaderboardCacheOutboxes.CountAsync());

        Assert.Equal(
            8,
            await context.LeaderboardCacheOutboxDeliveries.CountAsync());

        var progress = await context.ProfileProgress
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToListAsync();

        Assert.Equal(2, progress.Count);

        var dailyProgress = Assert.Single(
            progress, x => x.Kind == "daily");

        var bonusProgress = Assert.Single(
            progress, x => x.Kind == "bonus");

        Assert.Equal(175, dailyProgress.Xp);
        var streak = await context.UserStreaks.SingleAsync();
        Assert.Equal(userId, streak.UserId);
        Assert.Equal(1, streak.CurrentStreak);
        Assert.Equal(1, streak.BestStreak);
        Assert.Equal(dailyProgress.PlayedOn, streak.LastSolvedOn);
        Assert.Null(streak.SevenDayRewardedAtUtc);
        Assert.Null(streak.ThirtyDayRewardedAtUtc);
        Assert.Equal(200, bonusProgress.Xp);
        Assert.Equal(375, progress.Sum(x => x.Xp));

        Assert.Equal(
            bonusAttempt.Id,
            bonusProgress.PuzzleAttemptId);

        var achievements = await context.UserAchievements
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .OrderBy(x => x.AchievementId)
            .ToListAsync();

        Assert.Equal(
            new[]
            {
        "bonus_1",
        "first_solve",
        "hard_1",
        "perfect_1"
            },
            achievements.Select(x => x.AchievementId).ToArray());

        Assert.All(achievements, achievement =>
        {
            var expectedTime =
                achievement.AchievementId is "bonus_1" or "hard_1"
                    ? bonusProgress.CreatedAtUtc
                    : dailyProgress.CreatedAtUtc;

            Assert.Equal(
                expectedTime,
                achievement.UnlockedAtUtc);
        });
    }

    [PostgresFact]
    public async Task Future_move_index_is_rejected_without_changing_session()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var userId = await SeedConcurrencyScenarioAsync(database, "e2e4 e7e5 g1f3 b8c6");
        var sessionId = await StartRegisteredSessionAsync(database, userId);
        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);
            var error = await Assert.ThrowsAsync<AppException>(() => service.SubmitMoveAsync(
                new PuzzleMoveRequest { SessionId = sessionId, Uci = "b8c6", ExpectedMoveIndex = 3 }, userId));
            Assert.Equal(409, error.StatusCode);
            Assert.Equal("INVALID_MOVE_INDEX", error.ErrorCode);
        }
        await using var verificationContext = database.CreateContext();
        var session = await verificationContext.PuzzleGameSessions.AsNoTracking().SingleAsync(x => x.Id == sessionId);
        Assert.Equal(1, session.CurrentMoveIndex);
        Assert.Equal(0, session.WrongMoves);
        Assert.False(session.IsCompleted);
        Assert.Empty(await verificationContext.PuzzleAttempts.ToListAsync());
    }

    [PostgresFact]
    public async Task Stale_move_index_returns_current_state_without_penalty()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var userId = await SeedConcurrencyScenarioAsync(database, "e2e4 e7e5 g1f3 b8c6");
        var sessionId = await StartRegisteredSessionAsync(database, userId);
        await using (var context = database.CreateContext())
        {
            var first = await CreateService(context).SubmitMoveAsync(
                new PuzzleMoveRequest { SessionId = sessionId, Uci = "e7e5", ExpectedMoveIndex = 1 }, userId);
            Assert.Equal(3, first.CurrentMoveIndex);
        }
        await using (var context = database.CreateContext())
        {
            var stale = await CreateService(context).SubmitMoveAsync(
                new PuzzleMoveRequest { SessionId = sessionId, Uci = "b8c6", ExpectedMoveIndex = 1 }, userId);
            Assert.Equal(3, stale.CurrentMoveIndex);
            Assert.Equal(0, stale.WrongMoves);
            Assert.False(stale.IsCompleted);
        }
        await using var verificationContext = database.CreateContext();
        var session = await verificationContext.PuzzleGameSessions.AsNoTracking().SingleAsync(x => x.Id == sessionId);
        Assert.Equal(1, session.CurrentMoveIndex);
        Assert.Equal(0, session.WrongMoves);
        var live = Assert.IsType<GameSession>(await TestGameSessionStore.Create(verificationContext)
            .GetAsync(GameSessionType.Daily, session.Id));
        Assert.Equal(3, live.CurrentMoveIndex);
        Assert.Equal(0, live.WrongMoves);

        Assert.False(session.IsCompleted);
        Assert.Empty(await verificationContext.PuzzleAttempts.ToListAsync());
    }

    [PostgresFact]
    public async Task Wrong_move_at_current_index_is_penalized()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var userId = await SeedConcurrencyScenarioAsync(database, "e2e4 e7e5 g1f3 b8c6");
        var sessionId = await StartRegisteredSessionAsync(database, userId);
        await using var context = database.CreateContext();
        var result = await CreateService(context).SubmitMoveAsync(
            new PuzzleMoveRequest { SessionId = sessionId, Uci = "d7d5", ExpectedMoveIndex = 1 }, userId);
        Assert.Equal(1, result.CurrentMoveIndex);
        Assert.Equal(1, result.WrongMoves);
        Assert.False(result.IsCompleted);
        await using var verificationContext = database.CreateContext();
        var session = await verificationContext.PuzzleGameSessions.AsNoTracking().SingleAsync(x => x.Id == sessionId);
        Assert.Equal(1, session.CurrentMoveIndex);
        Assert.Equal(0, session.WrongMoves);
        var live = Assert.IsType<GameSession>(await TestGameSessionStore.Create(verificationContext)
            .GetAsync(GameSessionType.Daily, session.Id));
        Assert.Equal(1, live.CurrentMoveIndex);
        Assert.Equal(1, live.WrongMoves);

        Assert.False(session.IsCompleted);
    }

    [PostgresFact]
    public async Task Concurrent_bonus_moves_do_not_penalize_duplicate_request()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var userId = await SeedConcurrencyScenarioAsync(database);
        await using (var seedContext = database.CreateContext())
        {
            var bonusPuzzle = await seedContext.Puzzles.SingleAsync(x => x.LichessPuzzleId == "concurrency-bonus");
            bonusPuzzle.Moves = "e2e4 e7e5 g1f3 b8c6";
            await seedContext.SaveChangesAsync();
        }
        await CompleteRegisteredDailyPuzzleAsync(database, userId);
        await using (var startContext = database.CreateContext())
        {
            var bonus = await CreateService(startContext).StartBonusAsync(userId);
            Assert.True(bonus.IsEligible);
        }
        var results = await RunConcurrentlyAsync(database,
            service => service.SubmitBonusMoveAsync(new PuzzleMoveRequest { Uci = "e7e5", ExpectedMoveIndex = 1 }, userId),
            service => service.SubmitBonusMoveAsync(new PuzzleMoveRequest { Uci = "e7e5", ExpectedMoveIndex = 1 }, userId));
        Assert.Equal(3, results.First.CurrentMoveIndex);
        Assert.Equal(3, results.Second.CurrentMoveIndex);
        Assert.Equal(0, results.First.WrongMoves);
        Assert.Equal(0, results.Second.WrongMoves);
        await using var context = database.CreateContext();
        var assignment = await context.BonusPuzzleAssignments.AsNoTracking().SingleAsync(x => x.UserId == userId);
        Assert.Equal(1, assignment.CurrentMoveIndex);
        Assert.Equal(0, assignment.WrongMoves);
        var live = Assert.IsType<GameSession>(await TestGameSessionStore.Create(context)
            .GetAsync(GameSessionType.Bonus, assignment.Id));
        Assert.Equal(3, live.CurrentMoveIndex);
        Assert.Equal(0, live.WrongMoves);

        Assert.False(assignment.IsCompleted);
        Assert.Null(assignment.CompletedAtUtc);
        Assert.Null(assignment.PuzzleAttemptId);
        Assert.Equal(1, await context.PuzzleAttempts.CountAsync());
    }

    [PostgresFact]
    public async Task Repeated_final_bonus_move_preserves_completion_time()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var userId = await SeedConcurrencyScenarioAsync(database);
        await CompleteRegisteredDailyPuzzleAsync(database, userId);
        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);
            await service.StartBonusAsync(userId);
            var result = await service.SubmitBonusMoveAsync(new PuzzleMoveRequest { Uci = "e7e5", ExpectedMoveIndex = 1 }, userId);
            Assert.True(result.IsSolved);
        }
        DateTime? originalCompletedAt;
        await using (var context = database.CreateContext())
        {
            var assignment = await context.BonusPuzzleAssignments.AsNoTracking().SingleAsync(x => x.UserId == userId);
            Assert.Null(assignment.CompletedAtUtc);
            var live = Assert.IsType<GameSession>(await TestGameSessionStore.Create(context)
                .GetAsync(GameSessionType.Bonus, assignment.Id));
            originalCompletedAt = live.CompletedAtUtc;
            Assert.NotNull(originalCompletedAt);
        }
        await using (var context = database.CreateContext())
        {
            var error = await Assert.ThrowsAsync<AppException>(() => CreateService(context).SubmitBonusMoveAsync(
                new PuzzleMoveRequest { Uci = "e7e5", ExpectedMoveIndex = 1 }, userId));
            Assert.Equal(409, error.StatusCode);
            Assert.Equal("BONUS_ALREADY_COMPLETED", error.ErrorCode);
        }
        await using var verificationContext = database.CreateContext();
        var finalAssignment = await verificationContext.BonusPuzzleAssignments.AsNoTracking().SingleAsync(x => x.UserId == userId);
        Assert.Null(finalAssignment.CompletedAtUtc);
        var liveResult = Assert.IsType<GameSession>(await TestGameSessionStore.Create(verificationContext)
            .GetAsync(GameSessionType.Bonus, finalAssignment.Id));
        Assert.Equal(originalCompletedAt, liveResult.CompletedAtUtc);
        Assert.Equal(0, liveResult.WrongMoves);
        Assert.Equal(2, liveResult.CurrentMoveIndex);
        Assert.Equal(0, finalAssignment.WrongMoves);
        Assert.Equal(1, finalAssignment.CurrentMoveIndex);
        Assert.Null(finalAssignment.PuzzleAttemptId);
    }

    [PostgresFact]
    public async Task Repeated_bonus_submission_returns_original_score()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var userId = await SeedConcurrencyScenarioAsync(database);
        await CompleteRegisteredDailyPuzzleAsync(database, userId);
        decimal originalScore;
        int originalSeconds;
        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);
            await service.StartBonusAsync(userId);
            var moveResult = await service.SubmitBonusMoveAsync(new PuzzleMoveRequest { Uci = "e7e5", ExpectedMoveIndex = 1 }, userId);
            Assert.True(moveResult.IsSolved);
            var result = await service.SubmitBonusAsync(userId);
            Assert.True(result.IsCompleted);
            originalScore = result.Score;
            originalSeconds = result.Seconds;
        }
        await using (var context = database.CreateContext())
        {
            var repeated = await CreateService(context).SubmitBonusAsync(userId);
            Assert.True(repeated.IsCompleted);
            Assert.Equal(originalScore, repeated.Score);
            Assert.Equal(originalSeconds, repeated.Seconds);
        }
        await using var verificationContext = database.CreateContext();
        var assignment = await verificationContext.BonusPuzzleAssignments.AsNoTracking().SingleAsync(x => x.UserId == userId);
        Assert.True(assignment.IsCompleted);
        Assert.NotNull(assignment.PuzzleAttemptId);
        var bonusAttempt = await verificationContext.PuzzleAttempts.AsNoTracking().SingleAsync(x => x.Id == assignment.PuzzleAttemptId);
        Assert.Equal(originalScore, bonusAttempt.Score);
        Assert.Equal(originalSeconds, bonusAttempt.Seconds);
        Assert.Equal(2, await verificationContext.PuzzleAttempts.CountAsync());
        Assert.Equal(2, await verificationContext.LeaderboardCacheOutboxes.CountAsync());
        Assert.Equal(8, await verificationContext.LeaderboardCacheOutboxDeliveries.CountAsync());
    }

    [PostgresFact]
    public async Task Daily_session_preserves_country_after_country_change()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId = await SeedConcurrencyScenarioAsync(database);

        await SetTestCountryAsync(database, userId, "TR");

        var sessionId = await StartRegisteredSessionAsync(
            database,
            userId);

        await using (var context = database.CreateContext())
        {
            var session = await context.PuzzleGameSessions
                .AsNoTracking()
                .SingleAsync(x => x.Id == sessionId);

            Assert.Equal("TR", session.CountryCode);
        }

        await SetTestCountryAsync(database, userId, "DE");

        var resumedSessionId = await StartRegisteredSessionAsync(
            database,
            userId);

        Assert.Equal(sessionId, resumedSessionId);

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            var result = await service.SubmitMoveAsync(
                new PuzzleMoveRequest
                {
                    SessionId = sessionId,
                    Uci = "e7e5"
                },
                userId);

            Assert.True(result.IsCompleted);
            Assert.NotNull(result.Score);
        }

        await using var verificationContext =
            database.CreateContext();

        var user = await verificationContext.Users
            .AsNoTracking()
            .SingleAsync(x => x.Id == userId);

        Assert.Equal("DE", user.CountryCode);

        var completedSession =
            await verificationContext.PuzzleGameSessions
                .AsNoTracking()
                .SingleAsync(x => x.Id == sessionId);

        Assert.True(completedSession.IsCompleted);
        Assert.Equal("TR", completedSession.CountryCode);

        var attempt = await verificationContext.PuzzleAttempts
            .AsNoTracking()
            .SingleAsync();

        Assert.Equal(userId, attempt.UserId);
        Assert.Equal("TR", attempt.CountryCode);

        var deliveries =
            await verificationContext.LeaderboardCacheOutboxDeliveries
                .AsNoTracking()
                .ToListAsync();

        Assert.Equal(8, deliveries.Count);

        Assert.Equal(
            4,
            deliveries.Count(x => x.CountryCode == null));

        Assert.Equal(
            4,
            deliveries.Count(x => x.CountryCode == "TR"));

        Assert.DoesNotContain(
            deliveries,
            x => x.CountryCode == "DE");

        Assert.All(deliveries, delivery =>
        {
            Assert.Equal(attempt.Score, delivery.TotalScore);
            Assert.Equal(1, delivery.SolvedCount);
        });
    }

    [PostgresFact]
    public async Task Daily_session_without_country_remains_global_only()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId = await SeedConcurrencyScenarioAsync(database);

        var sessionId = await StartRegisteredSessionAsync(
            database,
            userId);

        await using (var context = database.CreateContext())
        {
            var session = await context.PuzzleGameSessions
                .AsNoTracking()
                .SingleAsync(x => x.Id == sessionId);

            Assert.Null(session.CountryCode);
        }

        await SetTestCountryAsync(database, userId, "TR");

        var resumedSessionId = await StartRegisteredSessionAsync(
            database,
            userId);

        Assert.Equal(sessionId, resumedSessionId);

        await using (var context = database.CreateContext())
        {
            var result = await CreateService(context)
                .SubmitMoveAsync(
                    new PuzzleMoveRequest
                    {
                        SessionId = sessionId,
                        Uci = "e7e5"
                    },
                    userId);

            Assert.True(result.IsCompleted);
        }

        await using var verificationContext =
            database.CreateContext();

        var user = await verificationContext.Users
            .AsNoTracking()
            .SingleAsync(x => x.Id == userId);

        Assert.Equal("TR", user.CountryCode);

        var sessionAfterCompletion =
            await verificationContext.PuzzleGameSessions
                .AsNoTracking()
                .SingleAsync(x => x.Id == sessionId);

        Assert.Null(sessionAfterCompletion.CountryCode);

        var attempt = await verificationContext.PuzzleAttempts
            .AsNoTracking()
            .SingleAsync();

        Assert.Equal(userId, attempt.UserId);
        Assert.Null(attempt.CountryCode);

        var deliveries =
            await verificationContext.LeaderboardCacheOutboxDeliveries
                .AsNoTracking()
                .ToListAsync();

        Assert.Equal(4, deliveries.Count);

        Assert.All(deliveries, delivery =>
        {
            Assert.Null(delivery.CountryCode);
            Assert.Equal(attempt.Score, delivery.TotalScore);
            Assert.Equal(1, delivery.SolvedCount);
        });
    }

    [PostgresFact]
    public async Task Guest_session_has_no_country_or_leaderboard_outbox()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await database.SeedDailyPuzzleAsync(
            PuzzleAudience.Guest);

        const string clientId = "guest-country-test";

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            var session = await service.StartSessionAsync(
                null,
                clientId);

            Assert.NotNull(session.SessionId);

            var result = await service.SubmitMoveAsync(
                new PuzzleMoveRequest
                {
                    SessionId = session.SessionId,
                    ClientId = clientId,
                    Uci = "e7e5"
                },
                userId: null);

            Assert.True(result.IsCompleted);
        }

        await using var verificationContext =
            database.CreateContext();

        var savedSession =
            await verificationContext.PuzzleGameSessions
                .AsNoTracking()
                .SingleAsync();

        Assert.Null(savedSession.UserId);
        Assert.Null(savedSession.CountryCode);
        Assert.Equal(clientId, savedSession.ClientId);

        var attempt = await verificationContext.PuzzleAttempts
            .AsNoTracking()
            .SingleAsync();

        Assert.Null(attempt.UserId);
        Assert.Null(attempt.CountryCode);

        Assert.Equal(
            0,
            await verificationContext.LeaderboardCacheOutboxes
                .CountAsync());

        Assert.Equal(
            0,
            await verificationContext.LeaderboardCacheOutboxDeliveries
                .CountAsync());
    }

    [PostgresFact]
    public async Task Bonus_country_is_captured_at_start_not_assignment()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        await SetTestCountryAsync(database, userId, "TR");

        await CompleteRegisteredDailyPuzzleAsync(
            database,
            userId);

        await using (var context = database.CreateContext())
        {
            var assignment = await context.BonusPuzzleAssignments
                .AsNoTracking()
                .SingleAsync(x => x.UserId == userId);

            Assert.Null(assignment.CountryCode);
            Assert.Null(assignment.StartedAtUtc);
        }

        await SetTestCountryAsync(database, userId, "DE");

        await using (var context = database.CreateContext())
        {
            await CreateService(context)
                .StartBonusAsync(userId);
        }

        await using var verificationContext =
            database.CreateContext();

        var startedAssignment =
            await verificationContext.BonusPuzzleAssignments
                .AsNoTracking()
                .SingleAsync(x => x.UserId == userId);

        Assert.Equal("DE", startedAssignment.CountryCode);
        Assert.NotNull(startedAssignment.StartedAtUtc);
        Assert.False(startedAssignment.IsCompleted);

        var dailyAttempt =
            await verificationContext.PuzzleAttempts
                .AsNoTracking()
                .SingleAsync();

        Assert.Equal("TR", dailyAttempt.CountryCode);
    }

    [PostgresFact]
    public async Task Bonus_session_preserves_country_after_country_change()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        await SetTestCountryAsync(database, userId, "TR");

        await CompleteRegisteredDailyPuzzleAsync(
            database,
            userId);

        await using (var context = database.CreateContext())
        {
            await CreateService(context)
                .StartBonusAsync(userId);
        }

        DateTime? originalStartedAt;

        await using (var context = database.CreateContext())
        {
            var assignment = await context.BonusPuzzleAssignments
                .AsNoTracking()
                .SingleAsync(x => x.UserId == userId);

            Assert.Equal("TR", assignment.CountryCode);

            originalStartedAt = assignment.StartedAtUtc;

            Assert.NotNull(originalStartedAt);
        }

        await SetTestCountryAsync(database, userId, "DE");

        await using (var context = database.CreateContext())
        {
            await CreateService(context)
                .StartBonusAsync(userId);
        }

        await using (var context = database.CreateContext())
        {
            var assignment = await context.BonusPuzzleAssignments
                .AsNoTracking()
                .SingleAsync(x => x.UserId == userId);

            Assert.Equal("TR", assignment.CountryCode);

            Assert.Equal(
                originalStartedAt,
                assignment.StartedAtUtc);
        }

        decimal bonusScore;

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            var moveResult = await service.SubmitBonusMoveAsync(
                new PuzzleMoveRequest
                {
                    Uci = "e7e5",
                    ExpectedMoveIndex = 1
                },
                userId);

            Assert.True(moveResult.IsSolved);

            var result = await service.SubmitBonusAsync(userId);

            Assert.True(result.IsCompleted);

            bonusScore = result.Score;
        }

        await using var verificationContext =
            database.CreateContext();

        var user = await verificationContext.Users
            .AsNoTracking()
            .SingleAsync(x => x.Id == userId);

        Assert.Equal("DE", user.CountryCode);

        var completedAssignment =
            await verificationContext.BonusPuzzleAssignments
                .AsNoTracking()
                .SingleAsync(x => x.UserId == userId);

        Assert.True(completedAssignment.IsCompleted);
        Assert.Equal("TR", completedAssignment.CountryCode);
        Assert.NotNull(completedAssignment.PuzzleAttemptId);

        var attempts = await verificationContext.PuzzleAttempts
            .AsNoTracking()
            .ToListAsync();

        Assert.Equal(2, attempts.Count);

        Assert.All(
            attempts,
            attempt => Assert.Equal("TR", attempt.CountryCode));

        var bonusAttempt = Assert.Single(
            attempts,
            x => x.Id == completedAssignment.PuzzleAttemptId);

        Assert.Equal(bonusScore, bonusAttempt.Score);

        var deliveries =
            await verificationContext.LeaderboardCacheOutboxDeliveries
                .AsNoTracking()
                .ToListAsync();

        Assert.Equal(16, deliveries.Count);

        Assert.Equal(
            8,
            deliveries.Count(x => x.CountryCode == null));

        Assert.Equal(
            8,
            deliveries.Count(x => x.CountryCode == "TR"));

        Assert.DoesNotContain(
            deliveries,
            x => x.CountryCode == "DE");
    }

    [PostgresFact]
    public async Task Bonus_session_without_country_remains_global_only()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        await CompleteRegisteredDailyPuzzleAsync(
            database,
            userId);

        await using (var context = database.CreateContext())
        {
            await CreateService(context)
                .StartBonusAsync(userId);
        }

        await using (var context = database.CreateContext())
        {
            var assignment = await context.BonusPuzzleAssignments
                .AsNoTracking()
                .SingleAsync(x => x.UserId == userId);

            Assert.Null(assignment.CountryCode);
            Assert.NotNull(assignment.StartedAtUtc);
        }

        await SetTestCountryAsync(database, userId, "TR");

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            await service.StartBonusAsync(userId);

            var moveResult = await service.SubmitBonusMoveAsync(
                new PuzzleMoveRequest
                {
                    Uci = "e7e5",
                    ExpectedMoveIndex = 1
                },
                userId);

            Assert.True(moveResult.IsSolved);

            var result = await service.SubmitBonusAsync(userId);

            Assert.True(result.IsCompleted);
        }

        await using var verificationContext =
            database.CreateContext();

        var user = await verificationContext.Users
            .AsNoTracking()
            .SingleAsync(x => x.Id == userId);

        Assert.Equal("TR", user.CountryCode);

        var assignmentAfterCompletion =
            await verificationContext.BonusPuzzleAssignments
                .AsNoTracking()
                .SingleAsync(x => x.UserId == userId);

        Assert.True(assignmentAfterCompletion.IsCompleted);
        Assert.Null(assignmentAfterCompletion.CountryCode);
        Assert.NotNull(assignmentAfterCompletion.PuzzleAttemptId);

        var attempts = await verificationContext.PuzzleAttempts
            .AsNoTracking()
            .ToListAsync();

        Assert.Equal(2, attempts.Count);

        Assert.All(
            attempts,
            attempt => Assert.Null(attempt.CountryCode));

        var deliveries =
            await verificationContext.LeaderboardCacheOutboxDeliveries
                .AsNoTracking()
                .ToListAsync();

        Assert.Equal(8, deliveries.Count);

        Assert.All(
            deliveries,
            delivery => Assert.Null(delivery.CountryCode));
    }

    [PostgresFact]
    public async Task Daily_and_bonus_scores_remain_in_separate_countries()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        await SetTestCountryAsync(database, userId, "TR");

        await CompleteRegisteredDailyPuzzleAsync(
            database,
            userId);

        await SetTestCountryAsync(database, userId, "DE");

        decimal originalBonusScore;

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            await service.StartBonusAsync(userId);

            var moveResult = await service.SubmitBonusMoveAsync(
                new PuzzleMoveRequest
                {
                    Uci = "e7e5",
                    ExpectedMoveIndex = 1
                },
                userId);

            Assert.True(moveResult.IsSolved);

            var result = await service.SubmitBonusAsync(userId);

            Assert.True(result.IsCompleted);

            originalBonusScore = result.Score;
        }

        await SetTestCountryAsync(database, userId, "GB");

        await using (var context = database.CreateContext())
        {
            var repeated = await CreateService(context)
                .SubmitBonusAsync(userId);

            Assert.True(repeated.IsCompleted);

            Assert.Equal(
                originalBonusScore,
                repeated.Score);
        }

        await using var verificationContext =
            database.CreateContext();

        var attempts = await verificationContext.PuzzleAttempts
            .AsNoTracking()
            .ToListAsync();

        Assert.Equal(2, attempts.Count);

        var dailyAttempt = Assert.Single(
            attempts,
            x => x.CountryCode == "TR");

        var bonusAttempt = Assert.Single(
            attempts,
            x => x.CountryCode == "DE");

        Assert.Equal(originalBonusScore, bonusAttempt.Score);

        Assert.DoesNotContain(
            attempts,
            x => x.CountryCode == "GB");

        var assignment =
            await verificationContext.BonusPuzzleAssignments
                .AsNoTracking()
                .SingleAsync(x => x.UserId == userId);

        Assert.Equal("DE", assignment.CountryCode);
        Assert.Equal(bonusAttempt.Id, assignment.PuzzleAttemptId);

        Assert.Equal(
            2,
            await verificationContext.LeaderboardCacheOutboxes
                .CountAsync());

        var deliveries =
            await verificationContext.LeaderboardCacheOutboxDeliveries
                .AsNoTracking()
                .ToListAsync();

        Assert.Equal(16, deliveries.Count);

        var turkeyDeliveries = deliveries
            .Where(x => x.CountryCode == "TR")
            .ToList();

        var germanyDeliveries = deliveries
            .Where(x => x.CountryCode == "DE")
            .ToList();

        var globalDeliveries = deliveries
            .Where(x => x.CountryCode == null)
            .ToList();

        Assert.Equal(4, turkeyDeliveries.Count);
        Assert.Equal(4, germanyDeliveries.Count);
        Assert.Equal(8, globalDeliveries.Count);

        Assert.All(turkeyDeliveries, delivery =>
        {
            Assert.Equal(dailyAttempt.Score, delivery.TotalScore);
            Assert.Equal(1, delivery.SolvedCount);
        });

        Assert.All(germanyDeliveries, delivery =>
        {
            Assert.Equal(bonusAttempt.Score, delivery.TotalScore);
            Assert.Equal(1, delivery.SolvedCount);
        });

        var totalScore =
            dailyAttempt.Score + bonusAttempt.Score;

        var latestGlobalDeliveries = globalDeliveries
            .Where(x => x.SolvedCount == 2)
            .ToList();

        Assert.Equal(4, latestGlobalDeliveries.Count);

        Assert.All(latestGlobalDeliveries, delivery =>
        {
            Assert.Equal(totalScore, delivery.TotalScore);
        });

        Assert.DoesNotContain(
            deliveries,
            x => x.CountryCode == "GB");
    }


    [PostgresFact]
    public async Task Registered_daily_completion_unlocks_expected_achievements()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        await CompleteRegisteredDailyPuzzleAsync(
            database,
            userId);

        await using var context = database.CreateContext();

        var achievements = await context.UserAchievements
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .OrderBy(x => x.AchievementId)
            .ToListAsync();

        Assert.Equal(
            new[] { "first_solve", "perfect_1" },
            achievements.Select(x => x.AchievementId).ToArray());

        var progress = Assert.Single(
            await context.ProfileProgress
                .AsNoTracking()
                .Where(x => x.UserId == userId)
                .ToListAsync());

        Assert.Equal("daily", progress.Kind);
        Assert.Equal(175, progress.Xp);
        var streak = await context.UserStreaks.SingleAsync();
        Assert.Equal(userId, streak.UserId);
        Assert.Equal(1, streak.CurrentStreak);
        Assert.Equal(1, streak.BestStreak);
        Assert.Equal(progress.PlayedOn, streak.LastSolvedOn);
        Assert.Null(streak.SevenDayRewardedAtUtc);
        Assert.Null(streak.ThirtyDayRewardedAtUtc);

        Assert.All(achievements, achievement =>
        {
            Assert.Equal(
                progress.CreatedAtUtc,
                achievement.UnlockedAtUtc);
        });
    }


    [PostgresFact]
    public async Task Registered_bonus_completion_unlocks_expected_achievements()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        await CompleteRegisteredDailyPuzzleAsync(
            database,
            userId);

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            var bonus = await service.StartBonusAsync(userId);

            Assert.True(bonus.IsEligible);

            var move = await service.SubmitBonusMoveAsync(
                new PuzzleMoveRequest
                {
                    Uci = "e7e5",
                    ExpectedMoveIndex = 1
                },
                userId);

            Assert.True(move.IsSolved);

            var result =
                await service.SubmitBonusAsync(userId);

            Assert.True(result.IsCompleted);
        }

        await using var verificationContext =
            database.CreateContext();

        var achievements = await verificationContext
            .UserAchievements
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .OrderBy(x => x.AchievementId)
            .ToListAsync();

        Assert.Equal(
            new[]
            {
            "bonus_1",
            "first_solve",
            "hard_1",
            "perfect_1"
            },
            achievements.Select(x => x.AchievementId).ToArray());

        var progress = await verificationContext
            .ProfileProgress
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToListAsync();

        Assert.Equal(2, progress.Count);

        var daily = Assert.Single(
            progress, x => x.Kind == "daily");

        var bonusProgress = Assert.Single(
            progress, x => x.Kind == "bonus");

        Assert.Equal(175, daily.Xp);
        Assert.Equal(200, bonusProgress.Xp);
        Assert.Equal(375, progress.Sum(x => x.Xp));

        Assert.All(achievements, achievement =>
        {
            var expectedTime =
                achievement.AchievementId is "bonus_1" or "hard_1"
                    ? bonusProgress.CreatedAtUtc
                    : daily.CreatedAtUtc;

            Assert.Equal(
                expectedTime,
                achievement.UnlockedAtUtc);
        });
    }

    [PostgresFact]
    public async Task Guest_completion_does_not_award_profile_progress_or_achievements()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await database.SeedDailyPuzzleAsync(
            PuzzleAudience.Guest);

        const string clientId = "guest-achievement-test";

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            var session = await service.StartSessionAsync(
                null,
                clientId);

            Assert.NotNull(session.SessionId);

            var result = await service.SubmitMoveAsync(
                new PuzzleMoveRequest
                {
                    SessionId = session.SessionId,
                    ClientId = clientId,
                    Uci = "e7e5",
                    ExpectedMoveIndex = 1
                },
                userId: null);

            Assert.True(result.IsCompleted);
            Assert.NotNull(result.Score);
        }

        await using var verificationContext =
            database.CreateContext();

        var attempt = Assert.Single(
            await verificationContext.PuzzleAttempts
                .AsNoTracking()
                .ToListAsync());

        Assert.Null(attempt.UserId);
        Assert.Empty(await verificationContext.UserStreaks.ToListAsync());

        Assert.Empty(
            await verificationContext.ProfileProgress
                .AsNoTracking()
                .ToListAsync());

        Assert.Empty(
            await verificationContext.UserAchievements
                .AsNoTracking()
                .ToListAsync());
    }

    [PostgresFact]
    public async Task Repeated_daily_completion_preserves_original_achievements()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        var sessionId =
            await StartRegisteredSessionAsync(database, userId);

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            var result = await service.SubmitMoveAsync(
                new PuzzleMoveRequest
                {
                    SessionId = sessionId,
                    Uci = "e7e5",
                    ExpectedMoveIndex = 1
                },
                userId);

            Assert.True(result.IsCompleted);
        }

        Dictionary<string, DateTime> originalAchievements;

        await using (var context = database.CreateContext())
        {
            originalAchievements = await context.UserAchievements
                .AsNoTracking()
                .Where(x => x.UserId == userId)
                .ToDictionaryAsync(
                    x => x.AchievementId,
                    x => x.UnlockedAtUtc);

            Assert.Equal(2, originalAchievements.Count);
            Assert.Contains("first_solve", originalAchievements.Keys);
            Assert.Contains("perfect_1", originalAchievements.Keys);
        }

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            var repeated = await service.SubmitMoveAsync(
                new PuzzleMoveRequest
                {
                    SessionId = sessionId,
                    Uci = "e7e5",
                    ExpectedMoveIndex = 1
                },
                userId);

            Assert.True(repeated.IsCompleted);
        }

        await using var verificationContext =
            database.CreateContext();

        var finalAchievements = await verificationContext
            .UserAchievements
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToListAsync();

        Assert.Equal(2, finalAchievements.Count);

        Assert.All(finalAchievements, achievement =>
        {
            Assert.True(
                originalAchievements.ContainsKey(
                    achievement.AchievementId));

            Assert.Equal(
                originalAchievements[achievement.AchievementId],
                achievement.UnlockedAtUtc);
        });

        var attempt = Assert.Single(
            await verificationContext.PuzzleAttempts
                .AsNoTracking()
                .ToListAsync());

        var progress = Assert.Single(
            await verificationContext.ProfileProgress
                .AsNoTracking()
                .ToListAsync());

        Assert.Equal(userId, progress.UserId);
        Assert.Equal(attempt.Id, progress.PuzzleAttemptId);
        Assert.Equal("daily", progress.Kind);
        Assert.Equal(175, progress.Xp);
        var streak = await verificationContext.UserStreaks.SingleAsync();
        Assert.Equal(userId, streak.UserId);
        Assert.Equal(1, streak.CurrentStreak);
        Assert.Equal(1, streak.BestStreak);
        Assert.Equal(progress.PlayedOn, streak.LastSolvedOn);
        Assert.Null(streak.SevenDayRewardedAtUtc);
        Assert.Null(streak.ThirtyDayRewardedAtUtc);
    }

    [PostgresFact]
    public async Task Repeated_bonus_submission_preserves_original_achievements()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        await CompleteRegisteredDailyPuzzleAsync(
            database,
            userId);

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            var bonus = await service.StartBonusAsync(userId);

            Assert.True(bonus.IsEligible);

            var move = await service.SubmitBonusMoveAsync(
                new PuzzleMoveRequest
                {
                    Uci = "e7e5",
                    ExpectedMoveIndex = 1
                },
                userId);

            Assert.True(move.IsSolved);

            var result = await service.SubmitBonusAsync(userId);

            Assert.True(result.IsCompleted);
        }

        Dictionary<string, DateTime> originalAchievements;

        await using (var context = database.CreateContext())
        {
            originalAchievements = await context.UserAchievements
                .AsNoTracking()
                .Where(x => x.UserId == userId)
                .ToDictionaryAsync(
                    x => x.AchievementId,
                    x => x.UnlockedAtUtc);

            Assert.Equal(4, originalAchievements.Count);

            Assert.Contains("first_solve", originalAchievements.Keys);
            Assert.Contains("perfect_1", originalAchievements.Keys);
            Assert.Contains("bonus_1", originalAchievements.Keys);
            Assert.Contains("hard_1", originalAchievements.Keys);
        }

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            var repeated = await service.SubmitBonusAsync(userId);

            Assert.True(repeated.IsCompleted);
        }

        await using var verificationContext =
            database.CreateContext();

        var finalAchievements = await verificationContext
            .UserAchievements
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToListAsync();

        Assert.Equal(4, finalAchievements.Count);

        Assert.All(finalAchievements, achievement =>
        {
            Assert.True(
                originalAchievements.ContainsKey(
                    achievement.AchievementId));

            Assert.Equal(
                originalAchievements[achievement.AchievementId],
                achievement.UnlockedAtUtc);
        });

        var attempts = await verificationContext.PuzzleAttempts
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToListAsync();

        Assert.Equal(2, attempts.Count);

        var progress = await verificationContext.ProfileProgress
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToListAsync();

        Assert.Equal(2, progress.Count);

        var dailyProgress = Assert.Single(
            progress, x => x.Kind == "daily");

        var bonusProgress = Assert.Single(
            progress, x => x.Kind == "bonus");

        Assert.Equal(175, dailyProgress.Xp);
        Assert.Equal(200, bonusProgress.Xp);
        Assert.Equal(375, progress.Sum(x => x.Xp));
    }

    [PostgresFact]
    public async Task New_daily_session_does_not_award_duplicate_xp_or_achievements()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        var firstSessionId =
            await StartRegisteredSessionAsync(database, userId);

        await using (var context = database.CreateContext())
        {
            var result = await CreateService(context)
                .SubmitMoveAsync(
                    new PuzzleMoveRequest
                    {
                        SessionId = firstSessionId,
                        Uci = "e7e5",
                        ExpectedMoveIndex = 1
                    },
                    userId);

            Assert.True(result.IsCompleted);
            Assert.NotNull(result.Score);
        }

        Dictionary<string, DateTime> originalAchievements;

        await using (var context = database.CreateContext())
        {
            originalAchievements = await context.UserAchievements
                .AsNoTracking()
                .Where(x => x.UserId == userId)
                .ToDictionaryAsync(
                    x => x.AchievementId,
                    x => x.UnlockedAtUtc);

            Assert.Equal(2, originalAchievements.Count);
        }

        var secondSessionId =
            await StartRegisteredSessionAsync(database, userId);

        Assert.NotEqual(firstSessionId, secondSessionId);

        await using (var context = database.CreateContext())
        {
            var result = await CreateService(context)
                .SubmitMoveAsync(
                    new PuzzleMoveRequest
                    {
                        SessionId = secondSessionId,
                        Uci = "e7e5",
                        ExpectedMoveIndex = 1
                    },
                    userId);

            Assert.True(result.IsCompleted);
            Assert.NotNull(result.Score);
        }

        await using var verificationContext =
            database.CreateContext();

        var sessions = await verificationContext.PuzzleGameSessions
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToListAsync();

        Assert.Equal(2, sessions.Count);

        Assert.All(sessions, session =>
            Assert.True(session.IsCompleted));

        var attempt = Assert.Single(
            await verificationContext.PuzzleAttempts
                .AsNoTracking()
                .Where(x => x.UserId == userId)
                .ToListAsync());

        var progress = Assert.Single(
            await verificationContext.ProfileProgress
                .AsNoTracking()
                .Where(x => x.UserId == userId)
                .ToListAsync());

        Assert.Equal(attempt.Id, progress.PuzzleAttemptId);
        Assert.Equal(175, progress.Xp);

        var achievements = await verificationContext.UserAchievements
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToListAsync();

        Assert.Equal(2, achievements.Count);

        Assert.All(achievements, achievement =>
        {
            Assert.True(
                originalAchievements.ContainsKey(
                    achievement.AchievementId));

            Assert.Equal(
                originalAchievements[achievement.AchievementId],
                achievement.UnlockedAtUtc);
        });

        Assert.Equal(
            1,
            await verificationContext.LeaderboardCacheOutboxes
                .CountAsync());

        Assert.Equal(
            1,
            await verificationContext.BonusPuzzleAssignments
                .CountAsync());
    }

    [PostgresFact]
    public async Task Achievement_insert_failure_rolls_back_daily_completion()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        var sessionId =
            await StartRegisteredSessionAsync(database, userId);

        await using (var context = database.CreateContext())
        {
            await context.Database.ExecuteSqlRawAsync(
                """
            CREATE FUNCTION reject_achievement_insert()
            RETURNS trigger
            LANGUAGE plpgsql
            AS $$
            BEGIN
                RAISE EXCEPTION 'TEST_ACHIEVEMENT_INSERT_FAILURE';
            END;
            $$;

            CREATE TRIGGER reject_achievement_insert_trigger
            BEFORE INSERT ON "UserAchievements"
            FOR EACH ROW
            EXECUTE FUNCTION reject_achievement_insert();
            """);
        }

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            var exception =
                await Assert.ThrowsAsync<DbUpdateException>(
                    () => service.SubmitMoveAsync(
                        new PuzzleMoveRequest
                        {
                            SessionId = sessionId,
                            Uci = "e7e5",
                            ExpectedMoveIndex = 1
                        },
                        userId));

            var postgresException =
                Assert.IsType<PostgresException>(
                    exception.InnerException);

            Assert.Equal(
                "TEST_ACHIEVEMENT_INSERT_FAILURE",
                postgresException.MessageText);
        }

        await using (var context = database.CreateContext())
        {
            Assert.Empty(
                await context.PuzzleAttempts.ToListAsync());

            Assert.Empty(
                await context.ProfileProgress.ToListAsync());
            Assert.Empty(await context.UserStreaks.ToListAsync());

            Assert.Empty(
                await context.UserAchievements.ToListAsync());

            Assert.Empty(
                await context.LeaderboardCacheOutboxes.ToListAsync());

            Assert.Empty(
                await context.LeaderboardCacheOutboxDeliveries
                    .ToListAsync());

            Assert.Empty(
                await context.BonusPuzzleAssignments.ToListAsync());

            var session = await context.PuzzleGameSessions
                .AsNoTracking()
                .SingleAsync(x => x.Id == sessionId);

            Assert.False(session.IsCompleted);
            Assert.Null(session.CompletedAtUtc);
            Assert.Equal(1, session.CurrentMoveIndex);
            Assert.Equal(0, session.WrongMoves);

            await context.Database.ExecuteSqlRawAsync(
                """
            DROP TRIGGER reject_achievement_insert_trigger
            ON "UserAchievements";

            DROP FUNCTION reject_achievement_insert();
            """);
        }

        // Retry after removing the database failure.
        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            var result = await service.SubmitMoveAsync(
                new PuzzleMoveRequest
                {
                    SessionId = sessionId,
                    Uci = "e7e5",
                    ExpectedMoveIndex = 1
                },
                userId);

            Assert.True(result.IsCompleted);
            Assert.NotNull(result.Score);
        }

        await using var verificationContext =
            database.CreateContext();

        var attempt = Assert.Single(
            await verificationContext.PuzzleAttempts
                .AsNoTracking()
                .ToListAsync());

        var progress = Assert.Single(
            await verificationContext.ProfileProgress
                .AsNoTracking()
                .ToListAsync());

        Assert.Equal(attempt.Id, progress.PuzzleAttemptId);
        Assert.Equal(175, progress.Xp);

        var achievements = await verificationContext
            .UserAchievements
            .AsNoTracking()
            .OrderBy(x => x.AchievementId)
            .ToListAsync();

        Assert.Equal(
            new[] { "first_solve", "perfect_1" },
            achievements.Select(x => x.AchievementId).ToArray());

        Assert.Equal(
            1,
            await verificationContext.LeaderboardCacheOutboxes
                .CountAsync());

        Assert.Equal(
            4,
            await verificationContext.LeaderboardCacheOutboxDeliveries
                .CountAsync());

        Assert.Equal(
            1,
            await verificationContext.BonusPuzzleAssignments
                .CountAsync());

        var completedSession =
            await verificationContext.PuzzleGameSessions
                .AsNoTracking()
                .SingleAsync(x => x.Id == sessionId);

        Assert.True(completedSession.IsCompleted);
    }

    [PostgresFact]
    public async Task Achievement_insert_failure_rolls_back_bonus_completion()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        await CompleteRegisteredDailyPuzzleAsync(
            database,
            userId);

        Dictionary<string, DateTime> originalAchievements;

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            var bonus = await service.StartBonusAsync(userId);

            Assert.True(bonus.IsEligible);

            var move = await service.SubmitBonusMoveAsync(
                new PuzzleMoveRequest
                {
                    Uci = "e7e5",
                    ExpectedMoveIndex = 1
                },
                userId);

            Assert.True(move.IsSolved);

            originalAchievements = await context.UserAchievements
                .AsNoTracking()
                .Where(x => x.UserId == userId)
                .ToDictionaryAsync(
                    x => x.AchievementId,
                    x => x.UnlockedAtUtc);

            Assert.Equal(2, originalAchievements.Count);

            await context.Database.ExecuteSqlRawAsync(
                """
            CREATE FUNCTION reject_bonus_achievement_insert()
            RETURNS trigger
            LANGUAGE plpgsql
            AS $$
            BEGIN
                RAISE EXCEPTION 'TEST_BONUS_ACHIEVEMENT_FAILURE';
            END;
            $$;

            CREATE TRIGGER reject_bonus_achievement_trigger
            BEFORE INSERT ON "UserAchievements"
            FOR EACH ROW
            EXECUTE FUNCTION reject_bonus_achievement_insert();
            """);
        }

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            var exception =
                await Assert.ThrowsAsync<DbUpdateException>(
                    () => service.SubmitBonusAsync(userId));

            var postgresException =
                Assert.IsType<PostgresException>(
                    exception.InnerException);

            Assert.Equal(
                "TEST_BONUS_ACHIEVEMENT_FAILURE",
                postgresException.MessageText);
        }

        await using (var context = database.CreateContext())
        {
            Assert.Single(
                await context.PuzzleAttempts.ToListAsync());

            var progress = Assert.Single(
                await context.ProfileProgress
                    .AsNoTracking()
                    .ToListAsync());

            Assert.Equal("daily", progress.Kind);
            Assert.Equal(175, progress.Xp);

            var achievements = await context.UserAchievements
                .AsNoTracking()
                .ToListAsync();

            Assert.Equal(2, achievements.Count);

            Assert.All(achievements, achievement =>
            {
                Assert.True(
                    originalAchievements.ContainsKey(
                        achievement.AchievementId));

                Assert.Equal(
                    originalAchievements[achievement.AchievementId],
                    achievement.UnlockedAtUtc);
            });

            var assignment = await context.BonusPuzzleAssignments
                .AsNoTracking()
                .SingleAsync(x => x.UserId == userId);

            Assert.False(assignment.IsCompleted);
            Assert.Null(assignment.PuzzleAttemptId);

            Assert.Equal(
                1,
                await context.LeaderboardCacheOutboxes
                    .CountAsync());

            Assert.Equal(
                4,
                await context.LeaderboardCacheOutboxDeliveries
                    .CountAsync());

            await context.Database.ExecuteSqlRawAsync(
                """
            DROP TRIGGER reject_bonus_achievement_trigger
            ON "UserAchievements";

            DROP FUNCTION reject_bonus_achievement_insert();
            """);
        }

        // Retry after removing the database failure.
        await using (var context = database.CreateContext())
        {
            var result = await CreateService(context)
                .SubmitBonusAsync(userId);

            Assert.True(result.IsCompleted);
        }

        await using var verificationContext =
            database.CreateContext();

        Assert.Equal(
            2,
            await verificationContext.PuzzleAttempts.CountAsync());

        var finalProgress = await verificationContext
            .ProfileProgress
            .AsNoTracking()
            .ToListAsync();

        Assert.Equal(2, finalProgress.Count);
        Assert.Equal(375, finalProgress.Sum(x => x.Xp));

        var finalAchievements = await verificationContext
            .UserAchievements
            .AsNoTracking()
            .OrderBy(x => x.AchievementId)
            .ToListAsync();

        Assert.Equal(
            new[]
            {
            "bonus_1",
            "first_solve",
            "hard_1",
            "perfect_1"
            },
            finalAchievements
                .Select(x => x.AchievementId)
                .ToArray());

        Assert.All(
            finalAchievements.Where(
                x => originalAchievements.ContainsKey(x.AchievementId)),
            achievement =>
            {
                Assert.Equal(
                    originalAchievements[achievement.AchievementId],
                    achievement.UnlockedAtUtc);
            });

        var finalAssignment = await verificationContext
            .BonusPuzzleAssignments
            .AsNoTracking()
            .SingleAsync(x => x.UserId == userId);

        Assert.True(finalAssignment.IsCompleted);
        Assert.NotNull(finalAssignment.PuzzleAttemptId);

        var bonusProgress = Assert.Single(
            finalProgress, x => x.Kind == "bonus");

        Assert.Equal(200, bonusProgress.Xp);

        Assert.Equal(
            finalAssignment.PuzzleAttemptId,
            bonusProgress.PuzzleAttemptId);

        Assert.Equal(
            2,
            await verificationContext.LeaderboardCacheOutboxes
                .CountAsync());

        Assert.Equal(
            8,
            await verificationContext.LeaderboardCacheOutboxDeliveries
                .CountAsync());
    }

    [PostgresFact]
    public async Task Unlocked_achievements_remain_after_progress_is_removed()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        await CompleteRegisteredDailyPuzzleAsync(
            database,
            userId);

        Dictionary<string, DateTime> originalAchievements;

        await using (var context = database.CreateContext())
        {
            originalAchievements = await context.UserAchievements
                .AsNoTracking()
                .Where(x => x.UserId == userId)
                .ToDictionaryAsync(
                    x => x.AchievementId,
                    x => x.UnlockedAtUtc);

            Assert.Equal(2, originalAchievements.Count);

            Assert.Contains(
                "first_solve",
                originalAchievements.Keys);

            Assert.Contains(
                "perfect_1",
                originalAchievements.Keys);

            var progress = Assert.Single(
                await context.ProfileProgress
                    .Where(x => x.UserId == userId)
                    .ToListAsync());

            Assert.Equal(175, progress.Xp);

            // Simulate a correction of historical progress.
            context.ProfileProgress.Remove(progress);

            await context.SaveChangesAsync();
        }

        await using var verificationContext =
            database.CreateContext();

        Assert.Empty(
            await verificationContext.ProfileProgress
                .AsNoTracking()
                .Where(x => x.UserId == userId)
                .ToListAsync());

        var achievements = await verificationContext
            .UserAchievements
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .OrderBy(x => x.AchievementId)
            .ToListAsync();

        Assert.Equal(
            new[] { "first_solve", "perfect_1" },
            achievements.Select(x => x.AchievementId).ToArray());

        Assert.All(achievements, achievement =>
        {
            Assert.Equal(userId, achievement.UserId);

            Assert.Equal(
                originalAchievements[achievement.AchievementId],
                achievement.UnlockedAtUtc);
        });

        Assert.Single(
            await verificationContext.PuzzleAttempts
                .AsNoTracking()
                .Where(x => x.UserId == userId)
                .ToListAsync());
    }

    [PostgresFact]
    public async Task Database_rejects_duplicate_user_achievement()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        await CompleteRegisteredDailyPuzzleAsync(
            database,
            userId);

        DateTime originalUnlockedAtUtc;

        await using (var context = database.CreateContext())
        {
            var originalAchievement = await context.UserAchievements
                .AsNoTracking()
                .SingleAsync(x =>
                    x.UserId == userId &&
                    x.AchievementId == "first_solve");

            originalUnlockedAtUtc =
                originalAchievement.UnlockedAtUtc;

            context.UserAchievements.Add(new UserAchievement
            {
                UserId = userId,
                AchievementId = "first_solve",
                UnlockedAtUtc = originalUnlockedAtUtc.AddMinutes(1)
            });

            var exception =
                await Assert.ThrowsAsync<DbUpdateException>(
                    () => context.SaveChangesAsync());

            var postgresException =
                Assert.IsType<PostgresException>(
                    exception.InnerException);

            Assert.Equal(
                PostgresErrorCodes.UniqueViolation,
                postgresException.SqlState);

            Assert.Equal(
                "IX_UserAchievements_UserId_AchievementId",
                postgresException.ConstraintName);
        }

        await using var verificationContext =
            database.CreateContext();

        var achievements = await verificationContext
            .UserAchievements
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .ToListAsync();

        Assert.Equal(2, achievements.Count);

        var firstSolve = Assert.Single(
            achievements, x => x.AchievementId == "first_solve");

        Assert.Equal(
            originalUnlockedAtUtc,
            firstSolve.UnlockedAtUtc);

        Assert.Single(
            achievements, x => x.AchievementId == "perfect_1");
    }


    [PostgresFact]
    public async Task Daily_completion_awards_seven_day_reward_at_first_threshold()
    {
        await VerifyFirstStreakRewardAsync(7, 100);
    }

    [PostgresFact]
    public async Task Daily_completion_awards_thirty_day_reward_at_first_threshold()
    {
        await VerifyFirstStreakRewardAsync(30, 600);
    }

    private static async Task VerifyFirstStreakRewardAsync(int threshold, int expectedReward)
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var userId = await SeedConcurrencyScenarioAsync(database);
        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        await SeedHistoricalStreakAsync(database, userId,
            today.AddDays(1 - threshold), threshold - 1);
        DateTime? originalSeven;
        await using (var context = database.CreateContext())
        {
            var before = await context.UserStreaks.AsNoTracking().SingleAsync();
            Assert.Equal(threshold - 1, before.BestStreak);
            Assert.Equal(threshold == 7 ? 0 : 100, UserStreakService.GetRewardXp(before));
            originalSeven = before.SevenDayRewardedAtUtc;
            Assert.Null(before.ThirtyDayRewardedAtUtc);
        }
        await CompleteRegisteredDailyPuzzleAsync(database, userId);
        await using var verification = database.CreateContext();
        var streak = await verification.UserStreaks.AsNoTracking().SingleAsync();
        var progress = await verification.ProfileProgress.AsNoTracking()
            .SingleAsync(x => x.UserId == userId && x.PlayedOn == today);
        Assert.Equal(threshold, streak.CurrentStreak);
        Assert.Equal(threshold, streak.BestStreak);
        Assert.Equal(expectedReward, UserStreakService.GetRewardXp(streak));
        if (threshold == 7)
        {
            Assert.Equal(progress.CreatedAtUtc, streak.SevenDayRewardedAtUtc);
            Assert.Null(streak.ThirtyDayRewardedAtUtc);
        }
        else
        {
            Assert.Equal(originalSeven, streak.SevenDayRewardedAtUtc);
            Assert.Equal(progress.CreatedAtUtc, streak.ThirtyDayRewardedAtUtc);
        }
    }


    [PostgresFact]
    public async Task Seven_day_reward_is_awarded_once_across_separate_streaks()
    {
        await VerifyStreakRewardAsync(7, 100);
    }

    [PostgresFact]
    public async Task Thirty_day_reward_is_awarded_once_across_separate_streaks()
    {
        await VerifyStreakRewardAsync(30, 600);
    }

    private static async Task VerifyStreakRewardAsync(int threshold, int rewardXp)
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var userId = await SeedConcurrencyScenarioAsync(database);
        var today = DateOnly.FromDateTime(DateTime.UtcNow);

        // First streak ends before the second streak begins, leaving a gap.
        var firstEnd = today.AddDays(-threshold - 2);
        await SeedHistoricalStreakAsync(database, userId,
            firstEnd.AddDays(1 - threshold), threshold);

        DateTime? sevenReward;
        DateTime? thirtyReward;
        await using (var context = database.CreateContext())
        {
            var streak = await context.UserStreaks.AsNoTracking()
                .SingleAsync(x => x.UserId == userId);
            Assert.Equal(threshold, streak.BestStreak);
            Assert.Equal(0, UserStreakService.GetCurrentStreak(streak, today));
            Assert.Equal(rewardXp, UserStreakService.GetRewardXp(streak));
            sevenReward = streak.SevenDayRewardedAtUtc;
            thirtyReward = streak.ThirtyDayRewardedAtUtc;
            Assert.NotNull(sevenReward);
            if (threshold == 30)
                Assert.NotNull(thirtyReward);
            else
                Assert.Null(thirtyReward);
        }

        await SeedHistoricalStreakAsync(database, userId,
            today.AddDays(1 - threshold), threshold - 1);

        await using (var context = database.CreateContext())
        {
            var streak = await context.UserStreaks.AsNoTracking()
                .SingleAsync(x => x.UserId == userId);
            Assert.Equal(threshold - 1, UserStreakService.GetCurrentStreak(streak, today));
            Assert.Equal(rewardXp, UserStreakService.GetRewardXp(streak));
            Assert.Equal(sevenReward, streak.SevenDayRewardedAtUtc);
            Assert.Equal(thirtyReward, streak.ThirtyDayRewardedAtUtc);
        }

        // Complete the second streak through the actual daily puzzle flow.
        await CompleteRegisteredDailyPuzzleAsync(database, userId);
        // A fresh session on the same day must not award XP again.
        await CompleteRegisteredDailyPuzzleAsync(database, userId);

        await using var verification = database.CreateContext();
        var finalStreak = await verification.UserStreaks.AsNoTracking()
            .SingleAsync(x => x.UserId == userId);
        Assert.Equal(threshold, finalStreak.CurrentStreak);
        Assert.Equal(threshold, finalStreak.BestStreak);
        Assert.Equal(today, finalStreak.LastSolvedOn);
        Assert.Equal(sevenReward, finalStreak.SevenDayRewardedAtUtc);
        Assert.Equal(thirtyReward, finalStreak.ThirtyDayRewardedAtUtc);
        Assert.Equal(rewardXp, UserStreakService.GetRewardXp(finalStreak));

        var rows = await verification.ProfileProgress.AsNoTracking()
            .Where(x => x.UserId == userId).ToListAsync();
        Assert.Equal(threshold * 2, rows.Count);
        Assert.Single(rows, x => x.PlayedOn == today);
        Assert.Equal(threshold * 2 * 175, rows.Sum(x => x.Xp));
    }

    private static async Task SeedHistoricalStreakAsync(
        PostgresTestDatabase database, int userId, DateOnly start, int count)
    {
        for (var i = 0; i < count; i++)
        {
            var day = start.AddDays(i);
            var completedAt = day.ToDateTime(new TimeOnly(12, 0), DateTimeKind.Utc);
            await using var context = database.CreateContext();
            await using var transaction = await context.Database.BeginTransactionAsync();
            // Match the production lock order before updating profile state.
            await context.Database.ExecuteSqlInterpolatedAsync(
                $"""SELECT "Id" FROM "Users" WHERE "Id" = {userId} FOR UPDATE""");
            var puzzle = CreatePuzzle($"streak-history-{day:yyyyMMdd}", 1200);
            context.Puzzles.Add(puzzle);
            await context.SaveChangesAsync();
            var attempt = new PuzzleAttempt
            {
                UserId = userId,
                PuzzleId = puzzle.Id,
                PlayedOn = day,
                SubmittedAtUtc = completedAt,
                Seconds = 10,
                WrongMoves = 0,
                UsedHint = false,
                Score = 500m
            };
            context.PuzzleAttempts.Add(attempt);
            await context.SaveChangesAsync();
            context.ProfileProgress.Add(new ProfileProgress
            {
                UserId = userId,
                PuzzleAttemptId = attempt.Id,
                Kind = "daily",
                Xp = 175,
                DifficultyBonus = 25,
                WrongMoves = 0,
                UsedHint = false,
                PlayedOn = day,
                CreatedAtUtc = completedAt
            });
            await context.SaveChangesAsync();
            await UserStreakService.UpdateAsync(context, userId, completedAt, CancellationToken.None);
            await transaction.CommitAsync();
        }
    }

    // ---------------------------------------------------------
    // CONCURRENCY TEST HELPERS
    // ---------------------------------------------------------


    [PostgresFact]
    public async Task Daily_score_depletion_persists_zero_without_rewards()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        var sessionId =
            await StartRegisteredSessionAsync(database, userId);

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            for (var i = 0; i < 5; i++)
            {
                var result = await service.SubmitMoveAsync(
                    new PuzzleMoveRequest
                    {
                        SessionId = sessionId,
                        Uci = "d7d5",
                        ExpectedMoveIndex = 1,
                        OperationId = Guid.NewGuid()
                    },
                    userId);

                if (i < 4)
                {
                    Assert.False(result.IsScoreDepleted);
                    Assert.False(result.IsCompleted);
                }
                else
                {
                    Assert.True(result.IsScoreDepleted);
                    Assert.True(result.IsCompleted);
                    Assert.False(result.IsSolved);
                    Assert.Equal(0m, result.Score);
                }
            }
        }

        await using var verification =
            database.CreateContext();

        var attempt = Assert.Single(
            await verification.PuzzleAttempts
                .AsNoTracking()
                .ToListAsync());

        Assert.Equal(userId, attempt.UserId);
        Assert.Equal(0m, attempt.Score);
        Assert.Equal(5, attempt.WrongMoves);
        Assert.True(attempt.IsScoreDepleted);

        var session = await verification.PuzzleGameSessions
            .AsNoTracking()
            .SingleAsync(x => x.Id == sessionId);

        Assert.True(session.IsCompleted);
        Assert.True(session.IsScoreDepleted);

        Assert.Empty(
            await verification.ProfileProgress.ToListAsync());

        Assert.Empty(
            await verification.UserAchievements.ToListAsync());

        Assert.Empty(
            await verification.UserStreaks.ToListAsync());

        Assert.Empty(
            await verification.BonusPuzzleAssignments.ToListAsync());
    }


    [PostgresFact]
    public async Task Hint_is_available_once_per_player_move()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId = await SeedConcurrencyScenarioAsync(
            database,
            "e2e4 e7e5 g1f3 b8c6 d2d4 e5d4");

        var sessionId = await StartRegisteredSessionAsync(
            database, userId);

        await using var context = database.CreateContext();

        var service = CreateService(context);

        var initial = await service.GetSessionStatusAsync(
            sessionId, userId, null);

        Assert.True(initial.CanUseHint);
        Assert.Equal(0, initial.HintCount);

        var firstHint = await service.UseHintAsync(
            sessionId,
            userId,
            null,
            expectedMoveIndex: 1);

        Assert.Equal(1, firstHint.HintCount);
        Assert.True(firstHint.UsedHint);
        Assert.False(firstHint.CanUseHint);
        Assert.Equal("e7", firstHint.HintFromSquare);
        Assert.Equal("e5", firstHint.HintToSquare);

        var duplicate = await Assert.ThrowsAsync<AppException>(
            () => service.UseHintAsync(
                sessionId,
                userId,
                null,
                expectedMoveIndex: 1));

        Assert.Equal(409, duplicate.StatusCode);
        Assert.Equal("HINT_ALREADY_USED", duplicate.ErrorCode);

        var restored = await service.GetSessionStatusAsync(
            sessionId, userId, null);

        Assert.Equal(1, restored.HintCount);
        Assert.False(restored.CanUseHint);
        Assert.Equal("e7", restored.HintFromSquare);
        Assert.Equal("e5", restored.HintToSquare);

        var wrong = await service.SubmitMoveAsync(
            new PuzzleMoveRequest
            {
                SessionId = sessionId,
                Uci = "d7d5",
                ExpectedMoveIndex = 1,
                OperationId = Guid.NewGuid()
            },
            userId);

        Assert.Equal(1, wrong.WrongMoves);
        Assert.Equal(1, wrong.HintCount);
        Assert.False(wrong.CanUseHint);
        Assert.Equal(1, wrong.CurrentMoveIndex);

        var correct = await service.SubmitMoveAsync(
            new PuzzleMoveRequest
            {
                SessionId = sessionId,
                Uci = "e7e5",
                ExpectedMoveIndex = 1,
                OperationId = Guid.NewGuid()
            },
            userId);

        Assert.Equal(3, correct.CurrentMoveIndex);
        Assert.Equal(1, correct.HintCount);
        Assert.True(correct.CanUseHint);
        Assert.Null(correct.HintFromSquare);
        Assert.Null(correct.HintToSquare);

        await Task.Delay(500);

        var secondHint = await service.UseHintAsync(
            sessionId,
            userId,
            null,
            expectedMoveIndex: 3);

        Assert.Equal(2, secondHint.HintCount);
        Assert.False(secondHint.CanUseHint);
        Assert.Equal("b8", secondHint.HintFromSquare);
        Assert.Equal("c6", secondHint.HintToSquare);
    }


    [PostgresFact]
    public async Task Bonus_score_depletion_persists_zero_without_bonus_rewards()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        await CompleteRegisteredDailyPuzzleAsync(
            database, userId);

        await using (var context = database.CreateContext())
        {
            var service = CreateService(context);

            var bonus = await service.StartBonusAsync(userId);

            Assert.True(bonus.IsEligible);

            for (var i = 0; i < 5; i++)
            {
                var result = await service.SubmitBonusMoveAsync(
                    new PuzzleMoveRequest
                    {
                        Uci = "d7d5",
                        ExpectedMoveIndex = 1,
                        OperationId = Guid.NewGuid()
                    },
                    userId);

                if (i < 4)
                {
                    Assert.False(result.IsScoreDepleted);
                }
                else
                {
                    Assert.True(result.IsScoreDepleted);
                    Assert.True(result.IsCompleted);
                    Assert.False(result.IsSolved);
                    Assert.Equal(0m, result.Score);
                }
            }
        }

        await using var verification =
            database.CreateContext();

        var assignment = await verification
            .BonusPuzzleAssignments
            .AsNoTracking()
            .SingleAsync(x => x.UserId == userId);

        Assert.True(assignment.IsCompleted);
        Assert.True(assignment.IsScoreDepleted);
        Assert.NotNull(assignment.PuzzleAttemptId);

        var attempt = await verification.PuzzleAttempts
            .AsNoTracking()
            .SingleAsync(x => x.Id == assignment.PuzzleAttemptId);

        Assert.Equal(0m, attempt.Score);
        Assert.Equal(5, attempt.WrongMoves);
        Assert.True(attempt.IsScoreDepleted);

        Assert.Equal(
            2,
            await verification.PuzzleAttempts.CountAsync());

        var progress = Assert.Single(
            await verification.ProfileProgress.ToListAsync());

        Assert.Equal("daily", progress.Kind);
        Assert.Equal(175, progress.Xp);

        Assert.False(
            await verification.UserAchievements.AnyAsync(
                x => x.UserId == userId &&
                     x.AchievementId == "bonus_1"));

        var streak = await verification.UserStreaks
            .SingleAsync(x => x.UserId == userId);

        Assert.Equal(1, streak.CurrentStreak);
    }

    private static async Task SetTestCountryAsync(
    PostgresTestDatabase database,
    int userId,
    string? countryCode)
    {
        await using var context = database.CreateContext();

        var user = await context.Users
            .SingleAsync(x => x.Id == userId);

        var now = DateTime.UtcNow;

        user.CountryCode = countryCode;
        user.CountryChangedAtUtc = countryCode == null
            ? null
            : now;

        user.UpdatedAtUtc = now;

        await context.SaveChangesAsync();
    }

    private static async Task<int> SeedConcurrencyScenarioAsync(
        PostgresTestDatabase database,
        string dailyMoves = "e2e4 e7e5")
    {
        var today = DateOnly.FromDateTime(DateTime.UtcNow);

        var user = new User
        {
            Username = "concurrency-test-user",
            FirstName = "Concurrency",
            LastName = "Test",
            Email = "concurrency@example.test",
            EmailVerified = true,
            CreatedAtUtc = DateTime.UtcNow
        };

        var dailyPuzzle = CreatePuzzle(
            "concurrency-daily",
            rating: 1200);

        dailyPuzzle.Moves = dailyMoves;

        var bonusPuzzle = CreatePuzzle(
            "concurrency-bonus",
            rating: 2600);

        await using var context = database.CreateContext();

        context.Users.Add(user);

        context.Puzzles.AddRange(
            dailyPuzzle,
            bonusPuzzle);

        context.DailyPuzzles.Add(new DailyPuzzle
        {
            Puzzle = dailyPuzzle,
            PuzzleDate = today,
            Audience = PuzzleAudience.Registered
        });

        await context.SaveChangesAsync();

        return user.Id;
    }

    private static async Task<int> StartRegisteredSessionAsync(
        PostgresTestDatabase database,
        int userId)
    {
        await using var context = database.CreateContext();

        var service = CreateService(context);

        var session = await service.StartSessionAsync(
            userId,
            null);

        Assert.NotNull(session.SessionId);

        return session.SessionId!.Value;
    }

    private static async Task CompleteRegisteredDailyPuzzleAsync(
        PostgresTestDatabase database,
        int userId)
    {
        var sessionId = await StartRegisteredSessionAsync(
            database,
            userId);

        await using var context = database.CreateContext();

        var service = CreateService(context);

        var result = await service.SubmitMoveAsync(
            new PuzzleMoveRequest
            {
                SessionId = sessionId,
                Uci = "e7e5"
            },
            userId);

        Assert.True(result.IsCompleted);
        Assert.Equal(0, result.WrongMoves);
        Assert.False(result.UsedHint);
    }

    private static async Task<(T First, T Second)>
        RunConcurrentlyAsync<T>(
            PostgresTestDatabase database,
            Func<PuzzleService, Task<T>> firstOperation,
            Func<PuzzleService, Task<T>> secondOperation)
    {
        await using var firstContext =
            database.CreateContext();

        await using var secondContext =
            database.CreateContext();

        var firstService = CreateService(firstContext);
        var secondService = CreateService(secondContext);

        var startGate = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);

        var firstTask = Task.Run(async () =>
        {
            await startGate.Task;

            return await firstOperation(firstService);
        });

        var secondTask = Task.Run(async () =>
        {
            await startGate.Task;

            return await secondOperation(secondService);
        });

        startGate.SetResult(true);

        var results = await Task
            .WhenAll(firstTask, secondTask)
            .WaitAsync(TimeSpan.FromSeconds(30));

        return (results[0], results[1]);
    }

    private static PuzzleService CreateService(
        ApplicationDbContext context) =>
        new(
            context,
            NullLogger<PuzzleService>.Instance,
            new NoOpDailyPuzzleService(),
            new MemoryCache(new MemoryCacheOptions()),
            TestGameSessionStore.Create(context));

    private static Puzzle CreatePuzzle(
        string lichessPuzzleId,
        int rating) =>
        new()
        {
            LichessPuzzleId = lichessPuzzleId,
            Fen = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
            Moves = "e2e4 e7e5",
            Rating = rating,
            Popularity = 100,
            Themes = "opening",
            IsActive = true
        };

    private sealed class NoOpDailyPuzzleService
        : IDailyPuzzleService
    {
        public Task AssignDailyPuzzleAsync(
            DateOnly puzzleDate,
            CancellationToken cancellationToken = default)
            => Task.CompletedTask;
    }

    [PostgresFact]
    public async Task Recovery_finalizes_inactive_daily_session_with_zero_score()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        var sessionId =
            await StartRegisteredSessionAsync(database, userId);

        await using (var context = database.CreateContext())
        {
            await TestGameSessionStore.SetDailyTimingAsync(
                context,
                sessionId,
                DateTime.UtcNow.AddMinutes(-10));

            var store = TestGameSessionStore.Create(context);

            var game = Assert.IsType<GameSession>(
                await store.GetAsync(
                    GameSessionType.Daily, sessionId));

            Assert.Equal(GameSessionStatus.Active, game.Status);
            Assert.Empty(await context.PuzzleAttempts.ToListAsync());

            await CreateService(context).RecoverGameAsync(
                game, CancellationToken.None);
        }

        await using var verification = database.CreateContext();

        var attempt = Assert.Single(
            await verification.PuzzleAttempts
                .AsNoTracking()
                .ToListAsync());

        Assert.Equal(userId, attempt.UserId);
        Assert.Equal(0m, attempt.Score);
        Assert.Equal(0, attempt.WrongMoves);
        Assert.Equal(0, attempt.HintCount);
        Assert.False(attempt.UsedHint);
        Assert.True(attempt.IsScoreDepleted);

        var session = await verification.PuzzleGameSessions
            .AsNoTracking()
            .SingleAsync(x => x.Id == sessionId);

        Assert.True(session.IsCompleted);
        Assert.True(session.IsScoreDepleted);
        Assert.Equal(0m, session.CompletedScore);

        var finalized = Assert.IsType<GameSession>(
            await TestGameSessionStore.Create(verification)
                .GetAsync(GameSessionType.Daily, sessionId));

        Assert.True(finalized.IsFinalized);
        Assert.True(finalized.IsScoreDepleted);
        Assert.False(finalized.IsSolved);
        Assert.False(finalized.CanUseHint);

        Assert.Empty(await verification.ProfileProgress.ToListAsync());
        Assert.Empty(await verification.UserAchievements.ToListAsync());
        Assert.Empty(await verification.UserStreaks.ToListAsync());
        Assert.Empty(await verification.BonusPuzzleAssignments.ToListAsync());
    }

    [PostgresFact]
    public async Task Concurrent_recovery_persists_only_one_zero_score()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        var sessionId =
            await StartRegisteredSessionAsync(database, userId);

        await using var firstContext = database.CreateContext();
        await using var secondContext = database.CreateContext();

        await TestGameSessionStore.SetDailyTimingAsync(
            firstContext,
            sessionId,
            DateTime.UtcNow.AddMinutes(-10));

        var first = Assert.IsType<GameSession>(
            await TestGameSessionStore.Create(firstContext)
                .GetAsync(GameSessionType.Daily, sessionId));

        var second = Assert.IsType<GameSession>(
            await TestGameSessionStore.Create(secondContext)
                .GetAsync(GameSessionType.Daily, sessionId));

        await Task.WhenAll(
            CreateService(firstContext).RecoverGameAsync(
                first, CancellationToken.None),
            CreateService(secondContext).RecoverGameAsync(
                second, CancellationToken.None));

        await using var verification = database.CreateContext();

        var attempt = Assert.Single(
            await verification.PuzzleAttempts
                .AsNoTracking()
                .ToListAsync());

        Assert.Equal(0m, attempt.Score);
        Assert.True(attempt.IsScoreDepleted);

        var finalized = Assert.IsType<GameSession>(
            await TestGameSessionStore.Create(verification)
                .GetAsync(GameSessionType.Daily, sessionId));

        Assert.True(finalized.IsFinalized);

        // Repeating recovery must not create another attempt.
        await CreateService(verification).RecoverGameAsync(
            finalized, CancellationToken.None);

        Assert.Equal(
            1, await verification.PuzzleAttempts.CountAsync());

        Assert.Empty(await verification.ProfileProgress.ToListAsync());
        Assert.Empty(await verification.UserAchievements.ToListAsync());
        Assert.Empty(await verification.UserStreaks.ToListAsync());
        Assert.Empty(await verification.BonusPuzzleAssignments.ToListAsync());
    }

    [PostgresFact]
    public async Task Practice_completion_does_not_replace_depleted_daily_score()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        var sessionId =
            await StartRegisteredSessionAsync(database, userId);

        await using (var context = database.CreateContext())
        {
            await TestGameSessionStore.SetDailyTimingAsync(
                context,
                sessionId,
                DateTime.UtcNow.AddMinutes(-10));

            var game = Assert.IsType<GameSession>(
                await TestGameSessionStore.Create(context)
                    .GetAsync(GameSessionType.Daily, sessionId));

            await CreateService(context).RecoverGameAsync(
                game, CancellationToken.None);
        }

        int originalAttemptId;

        await using (var context = database.CreateContext())
        {
            var attempt = await context.PuzzleAttempts
                .AsNoTracking()
                .SingleAsync();

            originalAttemptId = attempt.Id;

            Assert.Equal(0m, attempt.Score);
            Assert.True(attempt.IsScoreDepleted);

            var status = await CreateService(context)
                .GetSessionStatusAsync(sessionId, userId, null);

            Assert.True(status.IsCompleted);
            Assert.True(status.IsScoreDepleted);
            Assert.False(status.IsSolved);
            Assert.Equal(0m, status.Score);
        }

        var practiceSessionId =
            await StartRegisteredSessionAsync(database, userId);

        Assert.NotEqual(sessionId, practiceSessionId);

        await using (var context = database.CreateContext())
        {
            var result = await CreateService(context)
                .SubmitMoveAsync(
                    new PuzzleMoveRequest
                    {
                        SessionId = practiceSessionId,
                        Uci = "e7e5",
                        ExpectedMoveIndex = 1,
                        OperationId = Guid.NewGuid()
                    },
                    userId);

            Assert.True(result.IsSolved);
            Assert.True(result.IsCompleted);
            Assert.False(result.IsScoreDepleted);
            Assert.True(result.Score > 0m);
        }

        await using var verification = database.CreateContext();

        var original = Assert.Single(
            await verification.PuzzleAttempts
                .AsNoTracking()
                .ToListAsync());

        Assert.Equal(originalAttemptId, original.Id);
        Assert.Equal(0m, original.Score);
        Assert.True(original.IsScoreDepleted);

        Assert.Empty(await verification.ProfileProgress.ToListAsync());
        Assert.Empty(await verification.UserAchievements.ToListAsync());
        Assert.Empty(await verification.UserStreaks.ToListAsync());
        Assert.Empty(await verification.BonusPuzzleAssignments.ToListAsync());
    }

    [PostgresFact]
    public async Task Recovery_finalizes_bonus_depleted_before_deadline()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var userId =
            await SeedConcurrencyScenarioAsync(database);

        await CompleteRegisteredDailyPuzzleAsync(
            database, userId);

        int assignmentId;

        await using (var context = database.CreateContext())
        {
            var bonus = await CreateService(context)
                .StartBonusAsync(userId);

            Assert.True(bonus.IsEligible);

            var assignment = await context.BonusPuzzleAssignments
                .AsNoTracking()
                .SingleAsync(x => x.UserId == userId);

            assignmentId = assignment.Id;

            await TestGameSessionStore.SetBonusTimingAsync(
                context,
                assignmentId,
                DateTime.UtcNow.AddSeconds(-290));

            var game = Assert.IsType<GameSession>(
                await TestGameSessionStore.Create(context)
                    .GetAsync(GameSessionType.Bonus, assignmentId));

            Assert.Equal(GameSessionStatus.Active, game.Status);
            Assert.True(game.DeadlineUtc > DateTime.UtcNow);

            await CreateService(context).RecoverGameAsync(
                game, CancellationToken.None);
        }

        await using var verification = database.CreateContext();

        var completed = await verification.BonusPuzzleAssignments
            .AsNoTracking()
            .SingleAsync(x => x.Id == assignmentId);

        Assert.True(completed.IsCompleted);
        Assert.True(completed.IsScoreDepleted);
        Assert.NotNull(completed.PuzzleAttemptId);

        var attempt = await verification.PuzzleAttempts
            .AsNoTracking()
            .SingleAsync(x => x.Id == completed.PuzzleAttemptId);

        Assert.Equal(0m, attempt.Score);
        Assert.True(attempt.IsScoreDepleted);
        Assert.Equal(0, attempt.WrongMoves);
        Assert.Equal(0, attempt.HintCount);

        var finalized = Assert.IsType<GameSession>(
            await TestGameSessionStore.Create(verification)
                .GetAsync(GameSessionType.Bonus, assignmentId));

        Assert.True(finalized.IsFinalized);
        Assert.True(finalized.IsScoreDepleted);
        Assert.False(finalized.IsSolved);

        Assert.Equal(
            2, await verification.PuzzleAttempts.CountAsync());

        var progress = Assert.Single(
            await verification.ProfileProgress.ToListAsync());

        Assert.Equal("daily", progress.Kind);
        Assert.Equal(175, progress.Xp);

        Assert.False(
            await verification.UserAchievements.AnyAsync(
                x => x.UserId == userId &&
                     x.AchievementId == "bonus_1"));

        var streak = await verification.UserStreaks
            .SingleAsync(x => x.UserId == userId);

        Assert.Equal(1, streak.CurrentStreak);
    }

}
