using DailyChessPuzzleApi.Models;

namespace DailyChessPuzzleApi.Services;

public partial class AuthService
{
    private static void InvalidatePendingEmailChange(User user)
    {
        user.PendingEmail = null;
        user.EmailChangeCodeHash = null;
        user.EmailChangeCodeExpiresAtUtc = null;
        user.EmailChangeFailedAttempts = 0;
    }
}