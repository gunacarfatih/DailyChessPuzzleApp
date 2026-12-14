namespace DailyChessPuzzleApi.DTOs.Social;

public sealed record FriendLeaderboardResponse(
    string Mode,
    string Period,
    int? DurationSeconds,
    int RankedUserCount,
    IReadOnlyList<FriendLeaderboardEntry> Entries,
    FriendLeaderboardEntry? CurrentUser);