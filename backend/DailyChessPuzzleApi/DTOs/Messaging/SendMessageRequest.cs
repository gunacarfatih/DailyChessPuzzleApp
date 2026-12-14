using System.ComponentModel.DataAnnotations;

namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed class SendMessageRequest
{
    public Guid ClientMessageId { get; set; }

    [Required]
    [MaxLength(1000)]
    public string Content { get; set; } = string.Empty;
}