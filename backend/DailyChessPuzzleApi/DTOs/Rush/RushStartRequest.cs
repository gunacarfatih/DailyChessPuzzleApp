using System.ComponentModel.DataAnnotations;

namespace DailyChessPuzzleApi.DTOs.Rush;

public sealed class RushStartRequest
{
    public int DurationSeconds { get; set; }
}