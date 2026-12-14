namespace DailyChessPuzzleApi.DTOs.Rush;

public sealed record RushLeaderboardResponse(
    int DurationSeconds,
    string Period,
    string? CountryCode,
    IReadOnlyList<RushLeaderboardEntry> Entries,
    RushLeaderboardEntry? CurrentUser);