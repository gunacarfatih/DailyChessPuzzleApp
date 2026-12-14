namespace DailyChessPuzzleApi.DTOs.Social;

public sealed record FriendListItem(
    SocialUserDto User,
    DateTime FriendsSinceUtc);