namespace DailyChessPuzzleApi.Services.Security;

public enum OtpPurpose
{
    EmailVerification,
    PasswordReset,
    AccountDeletion,
    Registration,
    LegacyVerification,
    EmailChange
}
