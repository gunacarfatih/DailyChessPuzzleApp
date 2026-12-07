using System.ComponentModel.DataAnnotations;

namespace DailyChessPuzzleApi.DTOs.Auth;

public sealed class DeleteAccountRequest
{
    [StringLength(1024)]
    public string? CurrentPassword { get; set; }

    [StringLength(6, MinimumLength = 6)]
    [RegularExpression(@"^[0-9]{6}$")]
    public string? VerificationCode { get; set; }
}