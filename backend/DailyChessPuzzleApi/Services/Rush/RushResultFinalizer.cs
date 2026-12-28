using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models.Rush;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Rush;

public sealed class RushResultFinalizer(
    ApplicationDbContext context,
    IRushSessionStore store,
    RushLeaderboardOutboxSignal? outboxSignal = null)
{
    public async Task FinalizeAsync(
        RushSession session,
        CancellationToken cancellationToken = default)
    {
        if (session.Status == RushSessionStatus.Active ||
            session.IsFinalized)
            return;

        if (!session.CompletedAtUtc.HasValue)
            throw new InvalidOperationException(
                "Rush completion time is missing.");

        if (session.UserId.HasValue)
        {
            var playedOn =
                DateOnly.FromDateTime(session.StartedAtUtc);

            var insertedOutboxCount = await context.Database.ExecuteSqlInterpolatedAsync(
                $"""
                WITH inserted AS (
                INSERT INTO "RushResults"
                (
                    "SessionId",
                    "UserId",
                    "CountryCode",
                    "DurationSeconds",
                    "Score",
                    "WrongMoves",
                    "CompletionReason",
                    "StartedAtUtc",
                    "CompletedAtUtc",
                    "PlayedOn"
                )
                SELECT
                    {session.Id},
                    u."Id",
                    {session.CountryCode},
                    {session.DurationSeconds},
                    {session.Score},
                    {session.WrongMoves},
                    {(int)session.Status},
                    {session.StartedAtUtc},
                    {session.CompletedAtUtc.Value},
                    {playedOn}
                FROM (
                    SELECT "Id"
                    FROM "Users"
                    WHERE "Id" = {session.UserId.Value}
                    FOR KEY SHARE
                ) u
                ON CONFLICT ("SessionId") DO NOTHING
                RETURNING
                    "DurationSeconds",
                    "CountryCode",
                    "PlayedOn"
                )
                INSERT INTO "RushLeaderboardOutboxes"
                (
                    "DurationSeconds",
                    "CountryCode",
                    "PlayedOn",
                    "CreatedAtUtc",
                    "RetryCount"
                )
                SELECT
                    "DurationSeconds",
                    "CountryCode",
                    "PlayedOn",
                    CURRENT_TIMESTAMP,
                    0
                FROM inserted
                WHERE {(int)session.Status} <> {(int)RushSessionStatus.Abandoned}
                """,
                cancellationToken);

            if (insertedOutboxCount > 0)
            {
                outboxSignal?.Notify();
            }
        }

        session.IsFinalized = true;

        var result = await store.TryUpdateAsync(
            session,
            session.Version);


        if (result.Result is not (
            RushUpdateResult.Success or
            RushUpdateResult.VersionConflict or
            RushUpdateResult.InvalidStatus))
        {
            throw new InvalidOperationException(
                "Rush finalization failed.");
        }
    }
}
