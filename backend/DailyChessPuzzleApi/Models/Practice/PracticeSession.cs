namespace DailyChessPuzzleApi.Models.Practice;

public sealed class PracticeSession
{
    public Guid Id { get; set; }

    public int? UserId { get; set; }

    public string? ClientId { get; set; }

    public PracticeDifficulty? Difficulty { get; set; }

    public List<string> Themes { get; set; } = [];

    public List<int> UsedPuzzleIds { get; set; } = [];

    public int CurrentPuzzleId { get; set; }

    public int CurrentMoveIndex { get; set; } = 1;

    public int CurrentWrongMoves { get; set; }

    public int CurrentHintCount { get; set; }

    public int CurrentCorrectMoves { get; set; }

    public List<int> HintedMoveIndices { get; set; } = [];

    public PracticePuzzleOutcome? CurrentOutcome { get; set; }

    public int SolvedCount { get; set; }

    public int PerfectCount { get; set; }

    public int SkippedCount { get; set; }

    public int RevealedCount { get; set; }

    public long TotalWrongMoves { get; set; }

    public long TotalCorrectMoves { get; set; }

    public long TotalHints { get; set; }

    public DateTime StartedAtUtc { get; set; }

    public DateTime PuzzleStartedAtUtc { get; set; }

    public DateTime LastActivityAtUtc { get; set; }

    public DateTime? CompletedAtUtc { get; set; }

    public List<PracticeAttempt> PendingAttempts { get; set; } = [];

    public long Version { get; set; }

    public PracticeSessionStatus Status { get; set; }
        = PracticeSessionStatus.Active;
}