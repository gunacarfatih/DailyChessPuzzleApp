using System.ComponentModel.DataAnnotations;
using DailyChessPuzzleApi.Models.Messaging;

namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed class ReportMessageRequest
{
    public MessageReportReason Reason { get; set; }

    [MaxLength(1000)]
    public string? Description { get; set; }
}