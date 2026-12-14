namespace DailyChessPuzzleApi.Models.Social;

public sealed record FriendLeaderboardScore(
    int UserId,
    string Username,
    string? CountryCode,
    decimal Score,
    int? SolvedCount);