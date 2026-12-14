namespace DailyChessPuzzleApi.Models.Rush;

public sealed class RushResult
{
    public Guid SessionId { get; set; }

    public int UserId { get; set; }

    public string? CountryCode { get; set; }

    public int DurationSeconds { get; set; }

    public int Score { get; set; }

    public int WrongMoves { get; set; }

    public RushSessionStatus CompletionReason { get; set; }

    public DateTime StartedAtUtc { get; set; }

    public DateTime CompletedAtUtc { get; set; }

    public DateOnly PlayedOn { get; set; }
}