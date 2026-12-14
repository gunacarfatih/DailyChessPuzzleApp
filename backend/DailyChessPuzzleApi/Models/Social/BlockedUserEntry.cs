namespace DailyChessPuzzleApi.Models.Social;

public sealed record BlockedUserEntry(
    int UserId,
    DateTime BlockedAtUtc);