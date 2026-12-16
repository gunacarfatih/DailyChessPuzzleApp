using System.ComponentModel.DataAnnotations;
using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.DTOs.Social;

public sealed class SocialPresenceBatchRequest
{
    [Required]
    [MinLength(1)]
    [MaxLength(50)]
    public List<SocialTargetRequest> Targets { get; set; } = [];
}

public sealed record SocialPresenceBatchItemDto(
    string PublicId,
    SocialPresenceStatus Status);