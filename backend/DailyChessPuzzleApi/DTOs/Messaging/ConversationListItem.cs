using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Models.Messaging;

namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record ConversationListItem(
    Guid ConversationId,
    SocialUserDto? OtherUser,
    ConversationStatus Status,
    MessageResponse? LastMessage,
    long UnreadCount,
    bool IsMuted,
    DateTime? MutedUntilUtc,
    DateTime UpdatedAtUtc);