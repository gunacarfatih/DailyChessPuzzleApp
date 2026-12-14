using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Social;
using DailyChessPuzzleApi.Services.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class SocialPostgresIntegrationTests
{
    private static FriendRequestService Requests(
        ApplicationDbContext context,
        SocialSettings? settings = null)
    {
        return new FriendRequestService(
            context,
            new SocialTransactionLocks(context),
            new SocialRelationshipQueries(context),
            new FriendRequestExpirationService(context),
            Options.Create(settings ?? new SocialSettings()));
    }

    private static FriendshipService Friendships(
        ApplicationDbContext context)
    {
        return new FriendshipService(
            context,
            new SocialTransactionLocks(context),
            new SocialRelationshipQueries(context));
    }

    private static async Task<int[]> SeedUsersAsync(
        ApplicationDbContext context,
        int count = 3)
    {
        var users = Enumerable.Range(1, count)
            .Select(index => new User
            {
                Username = $"social-test-{index}",
                FirstName = "Social",
                LastName = $"Test{index}",
                Email = $"social-{index}@example.test",
                EmailVerified = true,
                CreatedAtUtc = DateTime.UtcNow
            })
            .ToArray();

        context.Users.AddRange(users);
        await context.SaveChangesAsync();

        return users.Select(x => x.Id).ToArray();
    }

    [PostgresFact]
    public async Task Request_is_persisted_as_pending()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var response = await Requests(context)
            .SendAsync(users[0], users[1]);

        Assert.Equal(
            FriendRequestStatus.Pending,
            response.Status);

        var request = await context.FriendRequests
            .AsNoTracking()
            .SingleAsync();

        Assert.Equal(users[0], request.SenderId);
        Assert.Equal(users[1], request.RecipientId);
        Assert.Null(request.RespondedAtUtc);
        Assert.Equal(
            request.CreatedAtUtc.AddDays(30),
            request.ExpiresAtUtc);
    }

    [PostgresFact]
    public async Task Accept_creates_one_canonical_friendship()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var request = await Requests(context)
            .SendAsync(users[1], users[0]);

        var result = await Requests(context)
            .AcceptAsync(users[0], request.RequestId);

        Assert.Equal(
            FriendRequestStatus.Accepted,
            result.Status);

        var friendship = await context.Friendships
            .AsNoTracking()
            .SingleAsync();

        Assert.Equal(
            Math.Min(users[0], users[1]),
            friendship.UserAId);

        Assert.Equal(
            Math.Max(users[0], users[1]),
            friendship.UserBId);
    }

    [PostgresFact]
    public async Task Duplicate_send_returns_same_request()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var first = await Requests(context)
            .SendAsync(users[0], users[1]);

        var second = await Requests(context)
            .SendAsync(users[0], users[1]);

        Assert.Equal(first.RequestId, second.RequestId);

        Assert.Equal(
            1,
            await context.FriendRequests.CountAsync());
    }

    [PostgresFact]
    public async Task Reverse_request_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        await Requests(context)
            .SendAsync(users[0], users[1]);

        await Assert.ThrowsAsync<AppException>(
            () => Requests(context)
                .SendAsync(users[1], users[0]));

        Assert.Equal(
            1,
            await context.FriendRequests.CountAsync());
    }

    [PostgresFact]
    public async Task Self_request_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        await Assert.ThrowsAsync<AppException>(
            () => Requests(context)
                .SendAsync(users[0], users[0]));

        Assert.False(
            await context.FriendRequests.AnyAsync());
    }

    [PostgresFact]
    public async Task Third_party_cannot_accept_request()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var request = await Requests(context)
            .SendAsync(users[0], users[1]);

        await Assert.ThrowsAsync<AppException>(
            () => Requests(context)
                .AcceptAsync(users[2], request.RequestId));

        Assert.False(
            await context.Friendships.AnyAsync());

        Assert.Equal(
            FriendRequestStatus.Pending,
            await context.FriendRequests
                .Select(x => x.Status)
                .SingleAsync());
    }

    [PostgresFact]
    public async Task Sender_cannot_accept_own_request()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var request = await Requests(context)
            .SendAsync(users[0], users[1]);

        await Assert.ThrowsAsync<AppException>(
            () => Requests(context)
                .AcceptAsync(users[0], request.RequestId));

        Assert.False(
            await context.Friendships.AnyAsync());
    }

    [PostgresFact]
    public async Task Rejected_request_enforces_cooldown()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var request = await Requests(context)
            .SendAsync(users[0], users[1]);

        var result = await Requests(context)
            .RejectAsync(users[1], request.RequestId);

        Assert.Equal(
            FriendRequestStatus.Rejected,
            result.Status);

        await Assert.ThrowsAsync<AppException>(
            () => Requests(context)
                .SendAsync(users[0], users[1]));

        Assert.False(
            await context.Friendships.AnyAsync());
    }

    [PostgresFact]
    public async Task Sender_can_cancel_pending_request()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var request = await Requests(context)
            .SendAsync(users[0], users[1]);

        var result = await Requests(context)
            .CancelAsync(users[0], request.RequestId);

        Assert.Equal(
            FriendRequestStatus.Cancelled,
            result.Status);

        Assert.NotNull(result.RespondedAtUtc);
        Assert.False(
            await context.Friendships.AnyAsync());
    }

    [PostgresFact]
    public async Task Recipient_cannot_cancel_sender_request()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var request = await Requests(context)
            .SendAsync(users[0], users[1]);

        await Assert.ThrowsAsync<AppException>(
            () => Requests(context)
                .CancelAsync(users[1], request.RequestId));
    }

    [PostgresFact]
    public async Task Expired_request_cannot_be_accepted()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var request = await Requests(context)
            .SendAsync(users[0], users[1]);

        var entity = await context.FriendRequests
            .SingleAsync(x => x.Id == request.RequestId);

        entity.CreatedAtUtc = DateTime.UtcNow.AddDays(-31);
        entity.ExpiresAtUtc = DateTime.UtcNow.AddDays(-1);

        await context.SaveChangesAsync();

        await Assert.ThrowsAsync<AppException>(
            () => Requests(context)
                .AcceptAsync(users[1], request.RequestId));

        Assert.False(
            await context.Friendships.AnyAsync());

        Assert.Equal(
            FriendRequestStatus.Expired,
            await context.FriendRequests
                .Select(x => x.Status)
                .SingleAsync());
    }

    [PostgresFact]
    public async Task Removing_friend_deletes_relationship()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var request = await Requests(context)
            .SendAsync(users[0], users[1]);

        await Requests(context)
            .AcceptAsync(users[1], request.RequestId);

        await Friendships(context)
            .RemoveAsync(users[0], users[1]);

        Assert.False(
            await context.Friendships.AnyAsync());

        Assert.False(
            await context.UserBlocks.AnyAsync());
    }

    [PostgresFact]
    public async Task Blocking_removes_existing_friendship()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var request = await Requests(context)
            .SendAsync(users[0], users[1]);

        await Requests(context)
            .AcceptAsync(users[1], request.RequestId);

        await Friendships(context)
            .BlockAsync(users[0], users[1]);

        Assert.False(
            await context.Friendships.AnyAsync());

        Assert.Equal(
            1,
            await context.UserBlocks.CountAsync());
    }

    [PostgresFact]
    public async Task Blocking_cancels_pending_request()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        await Requests(context)
            .SendAsync(users[0], users[1]);

        await Friendships(context)
            .BlockAsync(users[1], users[0]);

        Assert.Equal(
            FriendRequestStatus.Cancelled,
            await context.FriendRequests
                .Select(x => x.Status)
                .SingleAsync());
    }

    [PostgresFact]
    public async Task Blocking_prevents_requests_in_both_directions()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        await Friendships(context)
            .BlockAsync(users[0], users[1]);

        await Assert.ThrowsAsync<AppException>(
            () => Requests(context)
                .SendAsync(users[0], users[1]));

        await Assert.ThrowsAsync<AppException>(
            () => Requests(context)
                .SendAsync(users[1], users[0]));
    }

    [PostgresFact]
    public async Task Unblocking_does_not_restore_friendship()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var request = await Requests(context)
            .SendAsync(users[0], users[1]);

        await Requests(context)
            .AcceptAsync(users[1], request.RequestId);

        await Friendships(context)
            .BlockAsync(users[0], users[1]);

        await Friendships(context)
            .UnblockAsync(users[0], users[1]);

        Assert.False(
            await context.UserBlocks.AnyAsync());

        Assert.False(
            await context.Friendships.AnyAsync());
    }

    [PostgresFact]
    public async Task Pending_request_limit_is_enforced()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var settings = new SocialSettings
        {
            MaximumOutgoingPendingRequests = 1
        };

        await Requests(context, settings)
            .SendAsync(users[0], users[1]);

        await Assert.ThrowsAsync<AppException>(
            () => Requests(context, settings)
                .SendAsync(users[0], users[2]));

        Assert.Equal(
            1,
            await context.FriendRequests.CountAsync());
    }

    [PostgresFact]
    public async Task Maximum_friend_limit_is_enforced()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var settings = new SocialSettings
        {
            MaximumFriends = 1
        };

        var request = await Requests(context, settings)
            .SendAsync(users[0], users[1]);

        await Requests(context, settings)
            .AcceptAsync(users[1], request.RequestId);

        await Assert.ThrowsAsync<AppException>(
            () => Requests(context, settings)
                .SendAsync(users[0], users[2]));

        Assert.Equal(
            1,
            await context.Friendships.CountAsync());
    }

    [PostgresFact]
    public async Task Privacy_can_disable_friend_requests()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        context.SocialPrivacySettings.Add(
            new SocialPrivacySettings
            {
                UserId = users[1],
                FriendRequests = SocialAudience.Nobody,
                UpdatedAtUtc = DateTime.UtcNow
            });

        await context.SaveChangesAsync();

        await Assert.ThrowsAsync<AppException>(
            () => Requests(context)
                .SendAsync(users[0], users[1]));
    }

    [PostgresFact]
    public async Task Unverified_user_cannot_receive_requests()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var target = await context.Users
            .SingleAsync(x => x.Id == users[1]);

        target.EmailVerified = false;
        await context.SaveChangesAsync();

        await Assert.ThrowsAsync<AppException>(
            () => Requests(context)
                .SendAsync(users[0], users[1]));
    }

    [PostgresFact]
    public async Task Concurrent_duplicate_requests_create_one_row()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        int[] users;

        await using (var seed = database.CreateContext())
        {
            users = await SeedUsersAsync(seed);
        }

        var gate = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);

        var tasks = Enumerable.Range(0, 5)
            .Select(async _ =>
            {
                await using var context =
                    database.CreateContext();

                await gate.Task;

                return await Requests(context)
                    .SendAsync(users[0], users[1]);
            })
            .ToArray();

        gate.SetResult(true);

        var results = await Task.WhenAll(tasks)
            .WaitAsync(TimeSpan.FromSeconds(40));

        Assert.Single(
            results.Select(x => x.RequestId).Distinct());

        await using var verify = database.CreateContext();

        Assert.Equal(
            1,
            await verify.FriendRequests.CountAsync());
    }

    [PostgresFact]
    public async Task Concurrent_accepts_create_one_friendship()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        int[] users;
        Guid requestId;

        await using (var seed = database.CreateContext())
        {
            users = await SeedUsersAsync(seed);

            var request = await Requests(seed)
                .SendAsync(users[0], users[1]);

            requestId = request.RequestId;
        }

        var gate = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);

        var tasks = Enumerable.Range(0, 5)
            .Select(async _ =>
            {
                await using var context =
                    database.CreateContext();

                await gate.Task;

                return await Requests(context)
                    .AcceptAsync(users[1], requestId);
            })
            .ToArray();

        gate.SetResult(true);

        var results = await Task.WhenAll(tasks)
            .WaitAsync(TimeSpan.FromSeconds(40));

        Assert.All(
            results,
            x => Assert.Equal(
                FriendRequestStatus.Accepted,
                x.Status));

        await using var verify = database.CreateContext();

        Assert.Equal(
            1,
            await verify.Friendships.CountAsync());
    }

    [PostgresFact]
    public async Task Concurrent_reverse_requests_preserve_unique_pair()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        int[] users;

        await using (var seed = database.CreateContext())
        {
            users = await SeedUsersAsync(seed);
        }

        var gate = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);

        async Task<bool> SendAsync(int sender, int recipient)
        {
            await using var context =
                database.CreateContext();

            await gate.Task;

            try
            {
                await Requests(context)
                    .SendAsync(sender, recipient);

                return true;
            }
            catch (AppException exception)
                when (exception.ErrorCode ==
                    "INCOMING_FRIEND_REQUEST_EXISTS")
            {
                return false;
            }
        }

        var first = SendAsync(users[0], users[1]);
        var second = SendAsync(users[1], users[0]);

        gate.SetResult(true);

        var results = await Task.WhenAll(first, second)
            .WaitAsync(TimeSpan.FromSeconds(40));

        Assert.Single(results.Where(x => x));

        await using var verify = database.CreateContext();

        Assert.Equal(
            1,
            await verify.FriendRequests.CountAsync());
    }

    [PostgresFact]
    public async Task Non_friends_can_request_messaging_by_default()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        var policy = new SocialAccessPolicy(
            context,
            new SocialRelationshipQueries(context));

        Assert.True(
            await policy.CanSendMessageRequestAsync(
                users[0], users[1]));

        Assert.False(
            await policy.CanSendBattleInviteAsync(
                users[0], users[1]));
    }

    [PostgresFact]
    public async Task Blocked_users_cannot_request_messaging()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedUsersAsync(context);

        await Friendships(context)
            .BlockAsync(users[0], users[1]);

        var policy = new SocialAccessPolicy(
            context,
            new SocialRelationshipQueries(context));

        Assert.False(
            await policy.CanSendMessageRequestAsync(
                users[0], users[1]));

        Assert.False(
            await policy.CanSendMessageRequestAsync(
                users[1], users[0]));
    }
}