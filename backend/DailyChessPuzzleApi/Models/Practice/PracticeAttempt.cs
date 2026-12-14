namespace DailyChessPuzzleApi.Models.Practice;

public sealed class PracticeAttempt
{
    public Guid Id { get; set; }

    public Guid SessionId { get; set; }

    public int UserId { get; set; }

    public int PuzzleId { get; set; }

    public int Rating { get; set; }

    public string Themes { get; set; } = string.Empty;

    public PracticePuzzleOutcome Outcome { get; set; }

    public int WrongMoves { get; set; }

    public int CorrectMoves { get; set; }

    public int HintCount { get; set; }

    public long DurationMilliseconds { get; set; }

    public DateTime StartedAtUtc { get; set; }

    public DateTime CompletedAtUtc { get; set; }
}