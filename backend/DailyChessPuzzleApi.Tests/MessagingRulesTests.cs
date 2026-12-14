using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Models.Social;
using DailyChessPuzzleApi.Services.Messaging;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class MessagingRulesTests
{
    [Theory]
    [InlineData(SocialAudience.Everyone, false, false, false,
        MessagingAccessResult.RequestRequired)]
    [InlineData(SocialAudience.Everyone, true, false, false,
        MessagingAccessResult.Direct)]
    [InlineData(SocialAudience.Everyone, false, false, true,
        MessagingAccessResult.Direct)]
    [InlineData(SocialAudience.FriendsOnly, false, false, false,
        MessagingAccessResult.Denied)]
    [InlineData(SocialAudience.FriendsOnly, false, false, true,
        MessagingAccessResult.Denied)]
    [InlineData(SocialAudience.FriendsOnly, true, false, false,
        MessagingAccessResult.Direct)]
    [InlineData(SocialAudience.Nobody, true, false, true,
        MessagingAccessResult.Denied)]
    [InlineData(SocialAudience.Everyone, true, true, true,
        MessagingAccessResult.Denied)]
    [InlineData(SocialAudience.Everyone, false, true, false,
        MessagingAccessResult.Denied)]
    [InlineData((SocialAudience)999, true, false, true,
        MessagingAccessResult.Denied)]
    public void Access_respects_privacy_and_relationship(
        SocialAudience audience,
        bool friends,
        bool blocked,
        bool accepted,
        MessagingAccessResult expected)
    {
        Assert.Equal(
            expected,
            MessagingRules.ResolveAccess(
                audience, friends, blocked, accepted));
    }

    [Theory]
    [InlineData(1, true)]
    [InlineData(2, true)]
    [InlineData(3, false)]
    [InlineData(0, false)]
    public void Conversation_requires_membership(
        int userId,
        bool expected)
    {
        var conversation = new Conversation
        {
            UserAId = 1,
            UserBId = 2
        };

        Assert.Equal(
            expected,
            MessagingRules.CanAccessConversation(
                conversation, userId));
    }

    [Theory]
    [InlineData(1, 2)]
    [InlineData(2, 1)]
    [InlineData(3, null)]
    public void Other_user_is_resolved_correctly(
        int userId,
        int? expected)
    {
        var conversation = new Conversation
        {
            UserAId = 1,
            UserBId = 2
        };

        Assert.Equal(
            expected,
            MessagingRules.GetOtherUserId(
                conversation, userId));
    }

    [Theory]
    [InlineData(-1, false)]
    [InlineData(0, true)]
    [InlineData(899, true)]
    [InlineData(900, false)]
    [InlineData(901, false)]
    public void Edit_window_has_exact_boundary(
        int seconds,
        bool expected)
    {
        var created = DateTime.UtcNow;

        var message = new Message
        {
            SenderId = 1,
            Type = MessageType.Text,
            CreatedAtUtc = created,
            Content = "Test"
        };

        Assert.Equal(
            expected,
            MessagingRules.CanEdit(
                message,
                1,
                created.AddSeconds(seconds),
                15));
    }

    [Theory]
    [InlineData(-1, false)]
    [InlineData(0, true)]
    [InlineData(899, true)]
    [InlineData(900, false)]
    [InlineData(901, false)]
    public void Delete_window_has_exact_boundary(
        int seconds,
        bool expected)
    {
        var created = DateTime.UtcNow;

        var message = new Message
        {
            SenderId = 1,
            Type = MessageType.Text,
            CreatedAtUtc = created,
            Content = "Test"
        };

        Assert.Equal(
            expected,
            MessagingRules.CanDeleteForEveryone(
                message,
                1,
                created.AddSeconds(seconds),
                15));
    }

    [Theory]
    [InlineData(MessageType.BattleInvite)]
    [InlineData(MessageType.BattleResult)]
    public void System_messages_cannot_be_modified(
        MessageType type)
    {
        var now = DateTime.UtcNow;

        var message = new Message
        {
            SenderId = 1,
            Type = type,
            CreatedAtUtc = now
        };

        Assert.False(
            MessagingRules.CanEdit(message, 1, now, 15));

        Assert.False(
            MessagingRules.CanDeleteForEveryone(
                message, 1, now, 15));
    }

    [Fact]
    public void Another_user_cannot_modify_message()
    {
        var now = DateTime.UtcNow;

        var message = new Message
        {
            SenderId = 1,
            Type = MessageType.Text,
            CreatedAtUtc = now
        };

        Assert.False(
            MessagingRules.CanEdit(message, 2, now, 15));

        Assert.False(
            MessagingRules.CanDeleteForEveryone(
                message, 2, now, 15));
    }

    [Fact]
    public void Deleted_message_cannot_be_modified()
    {
        var now = DateTime.UtcNow;

        var message = new Message
        {
            SenderId = 1,
            Type = MessageType.Text,
            CreatedAtUtc = now,
            DeletedForEveryoneAtUtc = now
        };

        Assert.False(
            MessagingRules.CanEdit(message, 1, now, 15));

        Assert.False(
            MessagingRules.CanDeleteForEveryone(
                message, 1, now, 15));
    }
}