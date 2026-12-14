using System.ComponentModel.DataAnnotations;

namespace DailyChessPuzzleApi.DTOs.Rush;

public sealed class RushMoveRequest
{
    public Guid OperationId { get; set; }

    public int PuzzleId { get; set; }

    public long Version { get; set; }

    [Required]
    [RegularExpression("^[a-h][1-8][a-h][1-8][qrbn]?$")]
    public string Move { get; set; } = string.Empty;
}