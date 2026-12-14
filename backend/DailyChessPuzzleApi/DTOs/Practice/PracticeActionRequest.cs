using DailyChessPuzzleApi.Models.Practice;

namespace DailyChessPuzzleApi.DTOs.Practice;

public sealed class PracticeActionRequest
{
    public Guid OperationId { get; set; }

    public long Version { get; set; }

    public int PuzzleId { get; set; }

    public PracticeActionType Action { get; set; }

    public string? Move { get; set; }
}