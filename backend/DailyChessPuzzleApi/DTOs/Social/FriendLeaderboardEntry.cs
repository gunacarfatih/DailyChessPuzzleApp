namespace DailyChessPuzzleApi.DTOs.Social;

public sealed record FriendLeaderboardEntry(
    int Rank,
    SocialUserDto User,
    decimal Score,
    int? SolvedCount,
    bool IsCurrentUser);