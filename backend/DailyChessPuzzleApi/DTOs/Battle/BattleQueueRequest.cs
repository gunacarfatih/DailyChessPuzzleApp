using System.ComponentModel.DataAnnotations;

namespace DailyChessPuzzleApi.DTOs.Battle;

public sealed class BattleQueueRequest
{
    [Range(180, 300)]
    public int DurationSeconds { get; set; }
}