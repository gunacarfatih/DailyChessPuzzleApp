using DailyChessPuzzleApi.Models.Rush;

namespace DailyChessPuzzleApi.DTOs.Rush;

public sealed record RushHistoryEntry(
    Guid SessionId,
    int DurationSeconds,
    int Score,
    int WrongMoves,
    RushSessionStatus CompletionReason,
    DateTime StartedAtUtc,
    DateTime CompletedAtUtc);