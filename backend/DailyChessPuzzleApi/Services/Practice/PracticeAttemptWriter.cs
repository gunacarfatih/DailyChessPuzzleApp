using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Practice;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Practice;

public sealed class PracticeAttemptWriter(
    ApplicationDbContext context)
{
    public async Task PersistAsync(
        PracticeSession session,
        CancellationToken cancellationToken = default)
    {
        if (!session.UserId.HasValue)
            return;

        foreach (var attempt in session.PendingAttempts)
        {
            if (attempt.SessionId != session.Id ||
                attempt.UserId != session.UserId.Value)
            {
                throw new InvalidOperationException(
                    "Invalid Practice attempt owner.");
            }

            await context.Database.ExecuteSqlInterpolatedAsync(
                $"""
                INSERT INTO "PracticeAttempts"
                (
                    "Id",
                    "SessionId",
                    "UserId",
                    "PuzzleId",
                    "Rating",
                    "Themes",
                    "Outcome",
                    "WrongMoves",
                    "CorrectMoves",
                    "HintCount",
                    "DurationMilliseconds",
                    "StartedAtUtc",
                    "CompletedAtUtc"
                )
                SELECT
                    {attempt.Id},
                    {attempt.SessionId},
                    u."Id",
                    {attempt.PuzzleId},
                    {attempt.Rating},
                    {attempt.Themes},
                    {(int)attempt.Outcome},
                    {attempt.WrongMoves},
                    {attempt.CorrectMoves},
                    {attempt.HintCount},
                    {attempt.DurationMilliseconds},
                    {attempt.StartedAtUtc},
                    {attempt.CompletedAtUtc}
                FROM
                (
                    SELECT "Id"
                    FROM "Users"
                    WHERE "Id" = {attempt.UserId}
                    FOR KEY SHARE
                ) u
                ON CONFLICT ("SessionId", "PuzzleId")
                DO NOTHING
                """,
                cancellationToken);
        }
    }
}