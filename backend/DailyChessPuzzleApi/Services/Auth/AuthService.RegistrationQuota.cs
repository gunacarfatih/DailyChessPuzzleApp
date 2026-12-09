using DailyChessPuzzleApi.Exceptions;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services;

public partial class AuthService
{
    private async Task ConsumeRegistrationEmailQuotaAsync(
        string email,
        CancellationToken cancellationToken)
    {
        var cutoff = DateTime.UtcNow.AddHours(-24);

        await _context.RegistrationEmailQuotas
            .Where(x => x.LastSentAtUtc < cutoff)
            .ExecuteDeleteAsync(cancellationToken);

        var affected = await _context.Database
            .ExecuteSqlInterpolatedAsync($"""
                INSERT INTO "RegistrationEmailQuotas"
                (
                    "Email",
                    "WindowStartedAtUtc",
                    "LastSentAtUtc",
                    "SendCount"
                )
                VALUES
                (
                    {email},
                    CURRENT_TIMESTAMP,
                    CURRENT_TIMESTAMP,
                    1
                )
                ON CONFLICT ("Email")
                DO UPDATE SET
                    "WindowStartedAtUtc" =
                        CASE
                            WHEN "RegistrationEmailQuotas"."WindowStartedAtUtc"
                                <= CURRENT_TIMESTAMP - INTERVAL '1 hour'
                            THEN CURRENT_TIMESTAMP
                            ELSE "RegistrationEmailQuotas"."WindowStartedAtUtc"
                        END,
                    "LastSentAtUtc" = CURRENT_TIMESTAMP,
                    "SendCount" =
                        CASE
                            WHEN "RegistrationEmailQuotas"."WindowStartedAtUtc"
                                <= CURRENT_TIMESTAMP - INTERVAL '1 hour'
                            THEN 1
                            ELSE "RegistrationEmailQuotas"."SendCount" + 1
                        END
                WHERE
                    "RegistrationEmailQuotas"."LastSentAtUtc"
                        <= CURRENT_TIMESTAMP - INTERVAL '60 seconds'
                    AND
                    (
                        "RegistrationEmailQuotas"."SendCount" < 5
                        OR
                        "RegistrationEmailQuotas"."WindowStartedAtUtc"
                            <= CURRENT_TIMESTAMP - INTERVAL '1 hour'
                    );
                """, cancellationToken);

        if (affected != 1)
        {
            throw new AppException(
                429,
                "REGISTRATION_EMAIL_RATE_LIMIT_EXCEEDED");
        }
    }
}