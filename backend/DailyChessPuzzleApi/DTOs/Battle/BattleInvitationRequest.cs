using System.ComponentModel.DataAnnotations;
using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.DTOs.Battle;

public sealed class BattleInvitationRequest
{
    [Required]
    [StringLength(64)]
    public string Username { get; set; } = string.Empty;

    [Required]
    [StringLength(43, MinimumLength = 43)]
    public string PublicId { get; set; } = string.Empty;

    public int DurationSeconds { get; set; }

    public BattleMatchType MatchType { get; set; } =
        BattleMatchType.Friendly;

    public Guid? ConversationId { get; set; }

    public Guid? RematchOfId { get; set; }
}