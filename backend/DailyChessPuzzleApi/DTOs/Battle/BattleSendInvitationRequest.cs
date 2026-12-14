using System.ComponentModel.DataAnnotations;
using DailyChessPuzzleApi.DTOs.Social;

namespace DailyChessPuzzleApi.DTOs.Battle;

public sealed class BattleSendInvitationRequest
{
    [Required]
    public SocialTargetRequest Target { get; set; } = null!;

    [Required]
    public BattleInvitationRequest Invitation { get; set; } = null!;
}