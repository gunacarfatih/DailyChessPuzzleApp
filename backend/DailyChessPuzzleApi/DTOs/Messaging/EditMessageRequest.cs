using System.ComponentModel.DataAnnotations;

namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed class EditMessageRequest
{
    [Required]
    [MaxLength(1000)]
    public string Content { get; set; } = string.Empty;

    [Range(0, long.MaxValue)]
    public long Version { get; set; }
}