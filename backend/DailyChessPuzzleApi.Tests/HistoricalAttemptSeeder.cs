using Npgsql;
using NpgsqlTypes;

namespace DailyChessPuzzleApi.Tests;

internal static class HistoricalAttemptSeeder
{
    public static async Task<int> AddAsync(
        PostgresTestDatabase database,
        int puzzleId,
        int? userId,
        string? clientId,
        DateOnly playedOn,
        DateTime submittedAtUtc,
        int seconds = 10,
        int wrongMoves = 0,
        bool usedHint = false,
        decimal score = 500m)
    {
        await using var connection =
            new NpgsqlConnection(database.ConnectionString);

        await connection.OpenAsync();

        await using var command = new NpgsqlCommand("""
            INSERT INTO "PuzzleAttempts"
            (
                "PuzzleId",
                "UserId",
                "ClientId",
                "PlayedOn",
                "SubmittedAtUtc",
                "Seconds",
                "WrongMoves",
                "UsedHint",
                "Score"
            )
            VALUES
            (
                @puzzleId,
                @userId,
                @clientId,
                @playedOn,
                @submittedAtUtc,
                @seconds,
                @wrongMoves,
                @usedHint,
                @score
            )
            RETURNING "Id";
            """, connection);

        command.Parameters.AddWithValue("puzzleId", puzzleId);

        command.Parameters.Add("userId", NpgsqlDbType.Integer).Value =
            (object?)userId ?? DBNull.Value;

        command.Parameters.Add("clientId", NpgsqlDbType.Text).Value =
            (object?)clientId ?? DBNull.Value;

        command.Parameters.AddWithValue("playedOn", playedOn);
        command.Parameters.AddWithValue("submittedAtUtc", submittedAtUtc);
        command.Parameters.AddWithValue("seconds", seconds);
        command.Parameters.AddWithValue("wrongMoves", wrongMoves);
        command.Parameters.AddWithValue("usedHint", usedHint);
        command.Parameters.AddWithValue("score", score);

        return (int)(await command.ExecuteScalarAsync())!;
    }

    public static async Task AddBonusAsync(
        PostgresTestDatabase database,
        int userId,
        int puzzleId,
        int attemptId,
        DateOnly playedOn,
        DateTime submittedAtUtc)
    {
        await using var connection =
            new NpgsqlConnection(database.ConnectionString);

        await connection.OpenAsync();

        await using var command = new NpgsqlCommand("""
            INSERT INTO "BonusPuzzleAssignments"
            (
                "UserId",
                "PuzzleId",
                "PuzzleDate",
                "PuzzleAttemptId",
                "IsCompleted",
                "StartedAtUtc",
                "CompletedAtUtc",
                "CreatedAtUtc"
            )
            VALUES
            (
                @userId,
                @puzzleId,
                @playedOn,
                @attemptId,
                TRUE,
                @startedAtUtc,
                @submittedAtUtc,
                @submittedAtUtc
            );
            """, connection);

        command.Parameters.AddWithValue("userId", userId);
        command.Parameters.AddWithValue("puzzleId", puzzleId);
        command.Parameters.AddWithValue("attemptId", attemptId);
        command.Parameters.AddWithValue("playedOn", playedOn);

        command.Parameters.AddWithValue(
            "startedAtUtc",
            submittedAtUtc.AddSeconds(-10));

        command.Parameters.AddWithValue(
            "submittedAtUtc",
            submittedAtUtc);

        await command.ExecuteNonQueryAsync();
    }
}