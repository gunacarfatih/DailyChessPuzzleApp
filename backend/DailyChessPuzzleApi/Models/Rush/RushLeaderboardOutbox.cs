namespace DailyChessPuzzleApi.Models.Rush;

public sealed class RushLeaderboardOutbox
{
    public long Id { get; set; }

    public int DurationSeconds { get; set; }

    public string? CountryCode { get; set; }

    public DateOnly PlayedOn { get; set; }

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? ProcessedAtUtc { get; set; }

    public int RetryCount { get; set; }

    public DateTime? NextAttemptAtUtc { get; set; }
}