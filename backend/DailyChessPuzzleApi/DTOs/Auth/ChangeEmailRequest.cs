using System.ComponentModel.DataAnnotations;

namespace DailyChessPuzzleApi.DTOs.Auth;

public sealed class ChangeEmailRequest
{
    [Required]
    [EmailAddress]
    [MaxLength(254)]
    public string NewEmail { get; set; } = string.Empty;

    [Required]
    [MaxLength(128)]
    public string CurrentPassword { get; set; } = string.Empty;
}

public sealed class ConfirmEmailChangeRequest
{
    [Required]
    [EmailAddress]
    [MaxLength(254)]
    public string NewEmail { get; set; } = string.Empty;

    [Required]
    [MaxLength(128)]
    public string CurrentPassword { get; set; } = string.Empty;

    [Required]
    [RegularExpression("^[0-9]{6}$")]
    public string Code { get; set; } = string.Empty;
}