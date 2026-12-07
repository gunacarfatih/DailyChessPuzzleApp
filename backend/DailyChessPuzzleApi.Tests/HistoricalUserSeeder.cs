using Npgsql;

namespace DailyChessPuzzleApi.Tests;

/// <summary>
/// Seeds users using historical database columns without
/// depending on the current EF Core User model.
/// </summary>
internal static class HistoricalUserSeeder
{
    public static async Task<int> AddAsync(
        PostgresTestDatabase database,
        string username,
        string firstName,
        string lastName,
        DateTime createdAtUtc)
    {
        await using var connection =
            new NpgsqlConnection(database.ConnectionString);

        await connection.OpenAsync();

        await using var command = new NpgsqlCommand("""
            INSERT INTO "Users" (
                "Username",
                "Email",
                "FirstName",
                "LastName",
                "EmailVerified",
                "CreatedAtUtc"
            )
            VALUES (
                @username,
                @email,
                @firstName,
                @lastName,
                TRUE,
                @createdAtUtc
            )
            RETURNING "Id";
            """, connection);

        command.Parameters.AddWithValue(
            "username", username);

        command.Parameters.AddWithValue(
            "email", $"{username}@example.test");

        command.Parameters.AddWithValue(
            "firstName", firstName);

        command.Parameters.AddWithValue(
            "lastName", lastName);

        command.Parameters.AddWithValue(
            "createdAtUtc", createdAtUtc);

        var result = await command.ExecuteScalarAsync();

        return result is int id
            ? id
            : throw new InvalidOperationException(
                "Historical user could not be created.");
    }
}
