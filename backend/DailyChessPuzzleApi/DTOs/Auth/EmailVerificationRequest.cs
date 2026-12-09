using System.ComponentModel.DataAnnotations;

namespace DailyChessPuzzleApi.DTOs.Auth;





public sealed class RegistrationResponse
{
    public string Email { get; set; } = string.Empty;

    public bool EmailVerificationRequired { get; set; } = true;

    public string VerificationTicket { get; set; } = string.Empty;
}


public sealed class RegistrationVerificationRequest
{
    [Required]
    [RegularExpression("^[A-F0-9]{64}$")]
    public string VerificationTicket { get; set; } = string.Empty;

    [Required]
    [RegularExpression("^[0-9]{6}$")]
    public string Code { get; set; } = string.Empty;
}

public sealed class RegistrationResendRequest
{
    [Required]
    [RegularExpression("^[A-F0-9]{64}$")]
    public string VerificationTicket { get; set; } = string.Empty;
}