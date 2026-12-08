using System.ComponentModel.DataAnnotations;

namespace DailyChessPuzzleApi.Models;

public sealed class RegistrationEmailQuota
{
    [Key]
    [MaxLength(254)]
    public string Email { get; set; } = string.Empty;

    public DateTime WindowStartedAtUtc { get; set; }

    public DateTime LastSentAtUtc { get; set; }

    public int SendCount { get; set; }
}