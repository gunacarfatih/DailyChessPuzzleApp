using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Models.Social;
using DailyChessPuzzleApi.Services.Messaging;
using DailyChessPuzzleApi.Services.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class MessagingPostgresIntegrationTests
{
    private static async Task<int[]> SeedAsync(
        ApplicationDbContext context)
    {
        var users = Enumerable.Range(1, 3)
            .Select(i =>
            {
                var name = $"msg{i}_{Guid.NewGuid():N}";

                return new User
                {
                    Username = name,
                    Email = $"{name}@example.com",
                    FirstName = "Test",
                    LastName = "User",
                    EmailVerified = true,
                    PasswordHash = "test-password-hash"
                };
            })
            .ToArray();

        context.Users.AddRange(users);

        await context.SaveChangesAsync();

        return users.Select(x => x.Id).ToArray();
    }

    private static IOptions<MessagingSettings> Settings()
        => Options.Create(new MessagingSettings
        {
            Enabled = true
        });

    private static MessagingAccessPolicy Access(
        ApplicationDbContext context)
        => new(
            context,
            new SocialRelationshipQueries(context));

    private static ConversationService Conversations(
        ApplicationDbContext context)
        => new(
            context,
            new SocialTransactionLocks(context),
            new ConversationQueries(context),
            Access(context));

    private static MessageService Messages(
        ApplicationDbContext context)
        => new(
            context,
            new SocialTransactionLocks(context),
            new ConversationQueries(context),
            Access(context),
            new MessageRequestWriter(
                context,
                new MessageRequestQueries(context),
                Settings()),
            new MessageRequestQueries(context),
            new MessageContentValidator(Settings()),
            Settings());

    private static MessageRequestService Requests(
        ApplicationDbContext context)
        => new(
            context,
            new SocialTransactionLocks(context),
            new SocialRelationshipQueries(context),
            new ConversationQueries(context),
            new MessageRequestQueries(context),
            Access(context));

    private static MessageMutationService Mutations(
        ApplicationDbContext context)
        => new(
            context,
            new ConversationQueries(context),
            new MessageQueries(context),
            new MessageContentValidator(Settings()),
            new SocialTransactionLocks(context),
            Access(context),
            Settings());

    private static MessageReceiptService Receipts(
        ApplicationDbContext context)
        => new(
            context,
            new ConversationQueries(context),
            new MessageQueries(context),
            new SocialRelationshipQueries(context));

    private static FriendshipService Friendships(
        ApplicationDbContext context)
        => new(
            context,
            new SocialTransactionLocks(context),
            new SocialRelationshipQueries(context));

    private static SendMessageRequest Text(
        string content,
        Guid? clientId = null)
        => new()
        {
            ClientMessageId = clientId ?? Guid.NewGuid(),
            Content = content
        };

    private static async Task<Guid> OpenActiveAsync(
        ApplicationDbContext context,
        int sender,
        int recipient)
    {
        var conversation = await Conversations(context)
            .OpenAsync(sender, recipient);

        var sent = await Messages(context).SendAsync(
            sender,
            conversation.ConversationId,
            Text("Initial message"));

        Assert.NotNull(sent.MessageRequestId);

        await Requests(context).AcceptAsync(
            recipient,
            sent.MessageRequestId!.Value);

        return conversation.ConversationId;
    }

    [PostgresFact]
    public async Task Non_friends_create_pending_conversation()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var conversation = await Conversations(context)
            .OpenAsync(users[0], users[1]);

        Assert.Equal(
            ConversationStatus.Pending,
            conversation.Status);

        Assert.True(conversation.RequiresMessageRequest);
        Assert.False(conversation.CanSendDirectly);

        Assert.Equal(
            2,
            await context.ConversationMembers.CountAsync());
    }

    [PostgresFact]
    public async Task Opening_same_pair_reuses_conversation()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var first = await Conversations(context)
            .OpenAsync(users[0], users[1]);

        var second = await Conversations(context)
            .OpenAsync(users[1], users[0]);

        Assert.Equal(
            first.ConversationId,
            second.ConversationId);

        Assert.Equal(
            1,
            await context.Conversations.CountAsync());
    }

    [PostgresFact]
    public async Task First_message_creates_pending_request()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var conversation = await Conversations(context)
            .OpenAsync(users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0],
            conversation.ConversationId,
            Text("Hello"));

        Assert.NotNull(sent.MessageRequestId);
        Assert.Equal(1L, sent.Message.Sequence);

        Assert.Equal(
            MessageRequestStatus.Pending,
            await context.MessageRequests
                .Select(x => x.Status)
                .SingleAsync());
    }

    [PostgresFact]
    public async Task Second_message_requires_request_acceptance()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var conversation = await Conversations(context)
            .OpenAsync(users[0], users[1]);

        await Messages(context).SendAsync(
            users[0],
            conversation.ConversationId,
            Text("First"));

        await Assert.ThrowsAsync<AppException>(
            () => Messages(context).SendAsync(
                users[0],
                conversation.ConversationId,
                Text("Second")));

        Assert.Equal(
            1,
            await context.Messages.CountAsync());
    }

    [PostgresFact]
    public async Task Accepted_request_allows_non_friend_messages()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var reply = await Messages(context).SendAsync(
            users[1], id, Text("Reply"));

        Assert.Equal(2L, reply.Message.Sequence);
        Assert.Equal(
            ConversationStatus.Active,
            reply.ConversationStatus);

        Assert.Null(reply.MessageRequestId);

        Assert.False(
            await context.Friendships.AnyAsync());
    }

    [PostgresFact]
    public async Task Sender_cannot_accept_own_message_request()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var conversation = await Conversations(context)
            .OpenAsync(users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0],
            conversation.ConversationId,
            Text("Hello"));

        await Assert.ThrowsAsync<AppException>(
            () => Requests(context).AcceptAsync(
                users[0],
                sent.MessageRequestId!.Value));
    }

    [PostgresFact]
    public async Task Rejected_request_prevents_immediate_retry()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var conversation = await Conversations(context)
            .OpenAsync(users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0],
            conversation.ConversationId,
            Text("Hello"));

        await Requests(context).RejectAsync(
            users[1],
            sent.MessageRequestId!.Value);

        await Assert.ThrowsAsync<AppException>(
            () => Messages(context).SendAsync(
                users[0],
                conversation.ConversationId,
                Text("Retry")));
    }

    [PostgresFact]
    public async Task Third_party_cannot_read_conversation()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        await Assert.ThrowsAsync<AppException>(
            () => Messages(context)
                .GetHistoryAsync(users[2], id));
    }

    [PostgresFact]
    public async Task Third_party_cannot_send_message()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        await Assert.ThrowsAsync<AppException>(
            () => Messages(context).SendAsync(
                users[2], id, Text("Unauthorized")));
    }

    [PostgresFact]
    public async Task Duplicate_client_message_id_is_idempotent()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var request = Text("Same message");

        var first = await Messages(context).SendAsync(
            users[0], id, request);

        var second = await Messages(context).SendAsync(
            users[0], id, request);

        Assert.Equal(
            first.Message.MessageId,
            second.Message.MessageId);

        Assert.Equal(
            first.Message.Sequence,
            second.Message.Sequence);

        Assert.Equal(
            2,
            await context.Messages.CountAsync());
    }

    [PostgresFact]
    public async Task Reusing_client_id_with_other_content_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var clientId = Guid.NewGuid();

        await Messages(context).SendAsync(
            users[0], id, Text("Original", clientId));

        await Assert.ThrowsAsync<AppException>(
            () => Messages(context).SendAsync(
                users[0], id, Text("Changed", clientId)));
    }

    [PostgresFact]
    public async Task Blocking_prevents_messages_in_both_directions()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        await Friendships(context).BlockAsync(
            users[0], users[1]);

        await Assert.ThrowsAsync<AppException>(
            () => Messages(context).SendAsync(
                users[0], id, Text("Blocked")));

        await Assert.ThrowsAsync<AppException>(
            () => Messages(context).SendAsync(
                users[1], id, Text("Blocked")));
    }

    [PostgresFact]
    public async Task Blocking_cancels_pending_message_request()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var conversation = await Conversations(context)
            .OpenAsync(users[0], users[1]);

        await Messages(context).SendAsync(
            users[0],
            conversation.ConversationId,
            Text("Hello"));

        await Friendships(context).BlockAsync(
            users[1], users[0]);

        Assert.Equal(
            MessageRequestStatus.Cancelled,
            await context.MessageRequests
                .AsNoTracking()
                .Select(x => x.Status)
                .SingleAsync());

        Assert.Equal(
            ConversationStatus.Rejected,
            await context.Conversations
                .AsNoTracking()
                .Select(x => x.Status)
                .SingleAsync());
    }

    [PostgresFact]
    public async Task Privacy_nobody_prevents_new_conversation()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        context.SocialPrivacySettings.Add(
            new SocialPrivacySettings
            {
                UserId = users[1],
                Messages = SocialAudience.Nobody,
                UpdatedAtUtc = DateTime.UtcNow
            });

        await context.SaveChangesAsync();

        await Assert.ThrowsAsync<AppException>(
            () => Conversations(context)
                .OpenAsync(users[0], users[1]));
    }

    [PostgresFact]
    public async Task Sender_can_edit_own_message()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0], id, Text("Original"));

        var edited = await Mutations(context).EditAsync(
            users[0],
            id,
            sent.Message.MessageId,
            new EditMessageRequest
            {
                Content = "Updated",
                Version = sent.Message.Version
            });

        Assert.Equal("Updated", edited.Content);
        Assert.NotNull(edited.EditedAtUtc);
        Assert.Equal(
            sent.Message.Version + 1,
            edited.Version);
    }

    [PostgresFact]
    public async Task Recipient_cannot_edit_sender_message()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0], id, Text("Original"));

        await Assert.ThrowsAsync<AppException>(
            () => Mutations(context).EditAsync(
                users[1],
                id,
                sent.Message.MessageId,
                new EditMessageRequest
                {
                    Content = "Unauthorized",
                    Version = sent.Message.Version
                }));
    }

    [PostgresFact]
    public async Task Stale_message_version_cannot_overwrite_edit()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0], id, Text("Original"));

        await Mutations(context).EditAsync(
            users[0],
            id,
            sent.Message.MessageId,
            new EditMessageRequest
            {
                Content = "First edit",
                Version = sent.Message.Version
            });

        await Assert.ThrowsAsync<AppException>(
            () => Mutations(context).EditAsync(
                users[0],
                id,
                sent.Message.MessageId,
                new EditMessageRequest
                {
                    Content = "Stale edit",
                    Version = sent.Message.Version
                }));
    }

    [PostgresFact]
    public async Task Delete_for_self_only_hides_from_requester()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0], id, Text("Personal deletion"));

        await Mutations(context).DeleteForSelfAsync(
            users[0], id, sent.Message.MessageId);

        var own = await Messages(context)
            .GetHistoryAsync(users[0], id);

        var other = await Messages(context)
            .GetHistoryAsync(users[1], id);

        Assert.DoesNotContain(
            own.Messages,
            x => x.MessageId == sent.Message.MessageId);

        Assert.Contains(
            other.Messages,
            x => x.MessageId == sent.Message.MessageId);
    }

    [PostgresFact]
    public async Task Personally_deleted_message_cannot_be_edited()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0], id, Text("Original"));

        await Mutations(context).DeleteForSelfAsync(
            users[0], id, sent.Message.MessageId);

        await Assert.ThrowsAsync<AppException>(
            () => Mutations(context).EditAsync(
                users[0],
                id,
                sent.Message.MessageId,
                new EditMessageRequest
                {
                    Content = "Hidden edit",
                    Version = sent.Message.Version
                }));
    }

    [PostgresFact]
    public async Task Delete_for_everyone_removes_message_content()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0], id, Text("Delete this"));

        await Mutations(context).DeleteForEveryoneAsync(
            users[0],
            id,
            sent.Message.MessageId,
            new DeleteMessageRequest
            {
                Version = sent.Message.Version
            });

        var entity = await context.Messages
            .AsNoTracking()
            .SingleAsync(x => x.Id == sent.Message.MessageId);

        Assert.Null(entity.Content);
        Assert.Null(entity.SystemPayloadJson);
        Assert.NotNull(entity.DeletedForEveryoneAtUtc);
    }

    [PostgresFact]
    public async Task Clearing_history_preserves_future_messages()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        await Mutations(context).ClearConversationAsync(
            users[0], id);

        var empty = await Messages(context)
            .GetHistoryAsync(users[0], id);

        Assert.Empty(empty.Messages);

        var sent = await Messages(context).SendAsync(
            users[1], id, Text("New message"));

        var history = await Messages(context)
            .GetHistoryAsync(users[0], id);

        Assert.Single(history.Messages);

        Assert.Equal(
            sent.Message.MessageId,
            history.Messages[0].MessageId);
    }

    [PostgresFact]
    public async Task Read_receipt_never_moves_backwards()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0], id, Text("Read this"));

        await Receipts(context).MarkReadAsync(
            users[1], id, sent.Message.Sequence);

        var result = await Receipts(context).MarkReadAsync(
            users[1], id, 0);

        Assert.Equal(
            sent.Message.Sequence,
            result.LastReadSequence);

        Assert.Equal(
            sent.Message.Sequence,
            result.LastDeliveredSequence);
    }

    [PostgresFact]
    public async Task Future_receipt_sequence_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        await Assert.ThrowsAsync<AppException>(
            () => Receipts(context).MarkReadAsync(
                users[1], id, 1000));
    }

    [PostgresFact]
    public async Task Unread_count_decreases_after_reading()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0], id, Text("Unread"));

        var unread = new UnreadMessagesService(context);

        var before = await unread.GetAsync(users[1]);

        Assert.True(before.UnreadMessages > 0);

        await Receipts(context).MarkReadAsync(
            users[1], id, sent.Message.Sequence);

        var after = await unread.GetAsync(users[1]);

        Assert.Equal(0L, after.UnreadMessages);
    }

    [PostgresFact]
    public async Task Concurrent_sends_have_unique_sequences()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        int[] users;
        Guid id;

        await using (var seed = database.CreateContext())
        {
            users = await SeedAsync(seed);

            id = await OpenActiveAsync(
                seed, users[0], users[1]);
        }

        var gate = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);

        var tasks = Enumerable.Range(0, 8)
            .Select(async i =>
            {
                await using var context =
                    database.CreateContext();

                await gate.Task;

                return await Messages(context).SendAsync(
                    users[i % 2],
                    id,
                    Text($"Concurrent {i}"));
            })
            .ToArray();

        gate.SetResult(true);

        var results = await Task.WhenAll(tasks)
            .WaitAsync(TimeSpan.FromSeconds(40));

        Assert.Equal(
            8,
            results.Select(x => x.Message.Sequence)
                .Distinct().Count());

        await using var verify = database.CreateContext();

        var sequences = await verify.Messages
            .Where(x => x.ConversationId == id)
            .OrderBy(x => x.Sequence)
            .Select(x => x.Sequence)
            .ToArrayAsync();

        Assert.Equal(
            Enumerable.Range(1, 9).Select(x => (long)x),
            sequences);
    }

    [PostgresFact]
    public async Task Concurrent_duplicate_sends_create_one_message()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        int[] users;
        Guid id;

        await using (var seed = database.CreateContext())
        {
            users = await SeedAsync(seed);

            id = await OpenActiveAsync(
                seed, users[0], users[1]);
        }

        var clientId = Guid.NewGuid();

        var gate = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);

        var tasks = Enumerable.Range(0, 5)
            .Select(async _ =>
            {
                await using var context =
                    database.CreateContext();

                await gate.Task;

                return await Messages(context).SendAsync(
                    users[0],
                    id,
                    Text("Duplicate", clientId));
            })
            .ToArray();

        gate.SetResult(true);

        var results = await Task.WhenAll(tasks)
            .WaitAsync(TimeSpan.FromSeconds(40));

        Assert.Single(
            results.Select(x => x.Message.MessageId)
                .Distinct());

        await using var verify = database.CreateContext();

        Assert.Equal(
            1,
            await verify.Messages.CountAsync(
                x => x.ClientMessageId == clientId));
    }

    [PostgresFact]
    public async Task History_pagination_has_no_duplicate_messages()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        for (var i = 0; i < 5; i++)
        {
            await Messages(context).SendAsync(
                users[0], id, Text($"Message {i}"));
        }

        var first = await Messages(context).GetHistoryAsync(
            users[1], id, pageSize: 3);

        Assert.Equal(3, first.Messages.Count);
        Assert.True(first.HasMore);
        Assert.NotNull(first.NextBeforeSequence);

        var second = await Messages(context).GetHistoryAsync(
            users[1],
            id,
            beforeSequence: first.NextBeforeSequence,
            pageSize: 3);

        Assert.Equal(3, second.Messages.Count);
        Assert.False(second.HasMore);

        var all = first.Messages
            .Concat(second.Messages)
            .ToArray();

        Assert.Equal(
            6,
            all.Select(x => x.MessageId).Distinct().Count());

        Assert.Equal(
            new long[] { 6, 5, 4, 3, 2, 1 },
            all.Select(x => x.Sequence));
    }

    [PostgresFact]
    public async Task History_rejects_invalid_page_size()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        await Assert.ThrowsAsync<AppException>(
            () => Messages(context).GetHistoryAsync(
                users[0], id, pageSize: 0));

        await Assert.ThrowsAsync<AppException>(
            () => Messages(context).GetHistoryAsync(
                users[0], id, pageSize: 51));
    }

    [PostgresFact]
    public async Task Sync_returns_new_messages_in_sequence_order()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        for (var i = 0; i < 4; i++)
        {
            await Messages(context).SendAsync(
                users[0], id, Text($"Sync {i}"));
        }

        var sync = new MessageSyncService(
            context,
            new ConversationQueries(context),
            Settings());

        var first = await sync.GetAsync(
            users[1], id,
            afterSequence: 1,
            pageSize: 2);

        Assert.True(first.HasMore);

        Assert.Equal(
            new long[] { 2, 3 },
            first.Messages.Select(x => x.Sequence));

        var second = await sync.GetAsync(
            users[1], id,
            afterSequence: first.NextAfterSequence,
            pageSize: 2);

        Assert.False(second.HasMore);

        Assert.Equal(
            new long[] { 4, 5 },
            second.Messages.Select(x => x.Sequence));

        Assert.Equal(5L, second.NextAfterSequence);
    }

    [PostgresFact]
    public async Task Sync_does_not_return_personally_deleted_message()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0], id, Text("Hidden"));

        await Mutations(context).DeleteForSelfAsync(
            users[1], id, sent.Message.MessageId);

        var sync = new MessageSyncService(
            context,
            new ConversationQueries(context),
            Settings());

        var result = await sync.GetAsync(
            users[1], id, afterSequence: 1);

        Assert.Empty(result.Messages);
        Assert.False(result.HasMore);

        Assert.Equal(
            sent.Message.Sequence,
            result.NextAfterSequence);
    }

    [PostgresFact]
    public async Task History_refresh_returns_latest_edited_content()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0], id, Text("Before"));

        await Mutations(context).EditAsync(
            users[0],
            id,
            sent.Message.MessageId,
            new EditMessageRequest
            {
                Content = "After",
                Version = sent.Message.Version
            });

        var history = await Messages(context)
            .GetHistoryAsync(users[1], id);

        var updated = Assert.Single(history.Messages, x => x.MessageId == sent.Message.MessageId);

        Assert.Equal("After", updated.Content);
        Assert.NotNull(updated.EditedAtUtc);
    }

    [PostgresFact]
    public async Task History_refresh_returns_deleted_tombstone()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0], id, Text("Delete"));

        await Mutations(context).DeleteForEveryoneAsync(
            users[0],
            id,
            sent.Message.MessageId,
            new DeleteMessageRequest
            {
                Version = sent.Message.Version
            });

        var history = await Messages(context)
            .GetHistoryAsync(users[1], id);

        var deleted = Assert.Single(history.Messages, x => x.MessageId == sent.Message.MessageId);

        Assert.Null(deleted.Content);
        Assert.NotNull(deleted.DeletedForEveryoneAtUtc);
    }

    [PostgresFact]
    public async Task Cleared_message_cannot_be_edited()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[0], id, Text("Before clear"));

        await Mutations(context).ClearConversationAsync(
            users[0], id);

        await Assert.ThrowsAsync<AppException>(
            () => Mutations(context).EditAsync(
                users[0],
                id,
                sent.Message.MessageId,
                new EditMessageRequest
                {
                    Content = "Invalid edit",
                    Version = sent.Message.Version
                }));
    }

    [PostgresFact]
    public async Task Privacy_change_blocks_existing_conversation_send()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        context.SocialPrivacySettings.Add(
            new SocialPrivacySettings
            {
                UserId = users[1],
                Messages = SocialAudience.Nobody,
                UpdatedAtUtc = DateTime.UtcNow
            });

        await context.SaveChangesAsync();

        await Assert.ThrowsAsync<AppException>(
            () => Messages(context).SendAsync(
                users[0], id, Text("Denied")));
    }

    [PostgresFact]
    public async Task Unblocking_restores_accepted_conversation_access()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        await Friendships(context).BlockAsync(
            users[0], users[1]);

        await Friendships(context).UnblockAsync(
            users[0], users[1]);

        var sent = await Messages(context).SendAsync(
            users[1], id, Text("After unblock"));

        Assert.Equal(
            ConversationStatus.Active,
            sent.ConversationStatus);

        Assert.False(
            await context.Friendships.AnyAsync());
    }

    [PostgresFact]
    public async Task Sender_rate_limit_is_enforced_in_database()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var id = await OpenActiveAsync(
            context, users[0], users[1]);

        var settings = Settings();

        settings.Value.MaximumMessagesPerMinute = 2;

        var service = new MessageService(
            context,
            new SocialTransactionLocks(context),
            new ConversationQueries(context),
            Access(context),
            new MessageRequestWriter(
                context,
                new MessageRequestQueries(context),
                settings),
            new MessageRequestQueries(context),
            new MessageContentValidator(settings),
            settings);

        await service.SendAsync(
            users[0], id, Text("Second"));

        var exception = await Assert.ThrowsAsync<AppException>(
            () => service.SendAsync(
                users[0], id, Text("Third")));

        Assert.Equal(
            "MESSAGE_RATE_LIMIT_EXCEEDED",
            exception.ErrorCode);

        Assert.Equal(
            2,
            await context.Messages.CountAsync(
                x => x.SenderId == users[0]));
    }

    [PostgresFact]
    public async Task Account_cleanup_anonymizes_deleted_sender()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        int[] users;
        Guid id;

        await using (var context = database.CreateContext())
        {
            users = await SeedAsync(context);

            id = await OpenActiveAsync(
                context, users[0], users[1]);
        }

        await using (var context = database.CreateContext())
        {
            await using var transaction =
                await context.Database.BeginTransactionAsync();

            await MessagingRelationshipCleanup
                .OnAccountDeletedAsync(
                    context,
                    users[0],
                    DateTime.UtcNow);

            await context.Users
                .Where(x => x.Id == users[0])
                .ExecuteDeleteAsync();

            await transaction.CommitAsync();
        }

        await using var verify = database.CreateContext();

        var conversation = await verify.Conversations
            .AsNoTracking()
            .SingleAsync(x => x.Id == id);

        Assert.Equal(
            ConversationStatus.Closed,
            conversation.Status);

        Assert.True(
            conversation.UserAId is null ||
            conversation.UserBId is null);

        var message = await verify.Messages
            .AsNoTracking()
            .SingleAsync(x => x.ConversationId == id);

        Assert.Null(message.SenderId);

        Assert.False(
            await verify.ConversationMembers.AnyAsync(
                x => x.UserId == users[0]));

        await Assert.ThrowsAsync<AppException>(
            () => Messages(verify).SendAsync(
                users[1], id, Text("Closed")));
    }

    [PostgresFact]
    public async Task Account_cleanup_cancels_pending_message_request()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        int[] users;
        Guid requestId;

        await using (var context = database.CreateContext())
        {
            users = await SeedAsync(context);

            var conversation = await Conversations(context)
                .OpenAsync(users[0], users[1]);

            var sent = await Messages(context).SendAsync(
                users[0],
                conversation.ConversationId,
                Text("Pending"));

            requestId = sent.MessageRequestId!.Value;
        }

        await using (var context = database.CreateContext())
        {
            await using var transaction =
                await context.Database.BeginTransactionAsync();

            await MessagingRelationshipCleanup
                .OnAccountDeletedAsync(
                    context,
                    users[0],
                    DateTime.UtcNow);

            await context.Users
                .Where(x => x.Id == users[0])
                .ExecuteDeleteAsync();

            await transaction.CommitAsync();
        }

        await using var verify = database.CreateContext();

        var request = await verify.MessageRequests
            .AsNoTracking()
            .SingleAsync(x => x.Id == requestId);

        Assert.Equal(
            MessageRequestStatus.Cancelled,
            request.Status);

        Assert.Null(request.SenderId);
        Assert.NotNull(request.RespondedAtUtc);
    }

}