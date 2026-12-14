using System.ComponentModel.DataAnnotations;

namespace DailyChessPuzzleApi.DTOs.Social;

public sealed class SocialTargetRequest
{
    [Required]
    [StringLength(64)]
    public string Username { get; set; } = string.Empty;

    [Required]
    [StringLength(43, MinimumLength = 43)]
    public string PublicId { get; set; } = string.Empty;
}