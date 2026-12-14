using System.ComponentModel.DataAnnotations;

namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed class DeleteMessageRequest
{
    [Range(0, long.MaxValue)]
    public long Version { get; set; }
}