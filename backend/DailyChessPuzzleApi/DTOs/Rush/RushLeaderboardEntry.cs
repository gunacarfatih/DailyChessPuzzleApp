namespace DailyChessPuzzleApi.DTOs.Rush;

public sealed record RushLeaderboardEntry(
    int Rank,
    string PublicId,
    string Username,
    string? CountryCode,
    int Score);