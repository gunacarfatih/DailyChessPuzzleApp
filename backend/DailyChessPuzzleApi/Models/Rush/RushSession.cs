namespace DailyChessPuzzleApi.Models.Rush;

public sealed class RushSession
{
    public Guid Id { get; set; }

    public int? UserId { get; set; }

    public string? ClientId { get; set; }

    public string? CountryCode { get; set; }

    public int DurationSeconds { get; set; }

    public int Score { get; set; }

    public int WrongMoves { get; set; }

    public int CurrentPuzzleId { get; set; }

    public int CurrentMoveIndex { get; set; } = 1;

    public List<int> UsedPuzzleIds { get; set; } = [];

    public DateTime StartedAtUtc { get; set; }

    public DateTime DeadlineUtc { get; set; }

    public long DeadlineUnixMilliseconds { get; set; }

    public DateTime? CompletedAtUtc { get; set; }

    public RushSessionStatus Status { get; set; }
        = RushSessionStatus.Active;

    public long Version { get; set; }

    public bool IsFinalized { get; set; }
}