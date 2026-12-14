using System.ComponentModel.DataAnnotations;
using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.DTOs.Social;

public sealed class UserReportRequest
{
    [Required]
    public SocialTargetRequest Target { get; set; } = null!;

    public UserReportReason Reason { get; set; }

    [StringLength(1000)]
    public string? Description { get; set; }
}