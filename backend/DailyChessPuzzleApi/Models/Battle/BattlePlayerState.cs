namespace DailyChessPuzzleApi.Models.Battle;

public sealed class BattlePlayerState
{
    public int UserId { get; set; }

    public int RatingAtStart { get; set; }

    public int PuzzlePosition { get; set; }

    public int CurrentMoveIndex { get; set; } = 1;

    public int CurrentPuzzleWrongMoves { get; set; }

    public int SolvedCount { get; set; }

    public int SkippedCount { get; set; }

    public int WrongMoves { get; set; }

    public int CorrectMoves { get; set; }

    public decimal Score { get; set; }

    public long ActionVersion { get; set; }

    public bool IsReady { get; set; }

    public bool IsConnected { get; set; }

    public bool IsForfeited { get; set; }

    public bool IsPuzzleSequenceExhausted { get; set; }

    public DateTime? DisconnectedAtUtc { get; set; }

    public DateTime? ReconnectDeadlineUtc { get; set; }

    public DateTime? LastActionAtUtc { get; set; }
}