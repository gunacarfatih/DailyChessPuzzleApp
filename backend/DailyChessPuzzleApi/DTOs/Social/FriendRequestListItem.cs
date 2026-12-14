using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.DTOs.Social;

public sealed record FriendRequestListItem(
    Guid RequestId,
    SocialUserDto User,
    FriendRequestStatus Status,
    DateTime CreatedAtUtc,
    DateTime ExpiresAtUtc);