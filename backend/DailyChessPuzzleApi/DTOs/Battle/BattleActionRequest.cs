using System.ComponentModel.DataAnnotations;
using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.DTOs.Battle;

public sealed class BattleActionRequest
{
    public Guid OperationId { get; set; }

    public long Version { get; set; }

    public int PuzzleId { get; set; }

    public int PuzzlePosition { get; set; }

    public int CurrentMoveIndex { get; set; }

    public BattleActionType Action { get; set; }

    [StringLength(5)]
    public string? Move { get; set; }
}