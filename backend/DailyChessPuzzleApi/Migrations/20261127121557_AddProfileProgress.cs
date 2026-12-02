
using System;
using Microsoft.EntityFrameworkCore.Migrations;
using Npgsql.EntityFrameworkCore.PostgreSQL.Metadata;

#nullable disable

namespace DailyChessPuzzleApi.Migrations
{
    /// <inheritdoc />
    public partial class AddProfileProgress : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "ProfileProgress",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),
                    UserId = table.Column<int>(type: "integer", nullable: false),
                    PuzzleAttemptId = table.Column<int>(type: "integer", nullable: false),
                    Kind = table.Column<string>(type: "character varying(16)", maxLength: 16, nullable: false),
                    Xp = table.Column<int>(type: "integer", nullable: false),
                    DifficultyBonus = table.Column<int>(type: "integer", nullable: false),
                    WrongMoves = table.Column<int>(type: "integer", nullable: false),
                    UsedHint = table.Column<bool>(type: "boolean", nullable: false),
                    PlayedOn = table.Column<DateOnly>(type: "date", nullable: false),
                    CreatedAtUtc = table.Column<DateTime>(type: "timestamp with time zone", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_ProfileProgress", x => x.Id);
                    table.ForeignKey(
                        name: "FK_ProfileProgress_PuzzleAttempts_PuzzleAttemptId",
                        column: x => x.PuzzleAttemptId,
                        principalTable: "PuzzleAttempts",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_ProfileProgress_Users_UserId",
                        column: x => x.UserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_ProfileProgress_PuzzleAttemptId",
                table: "ProfileProgress",
                column: "PuzzleAttemptId");

            migrationBuilder.CreateIndex(
                name: "IX_ProfileProgress_UserId_PlayedOn_Kind",
                table: "ProfileProgress",
                columns: new[] { "UserId", "PlayedOn", "Kind" });

            migrationBuilder.CreateIndex(
                name: "IX_ProfileProgress_UserId_PuzzleAttemptId",
                table: "ProfileProgress",
                columns: new[] { "UserId", "PuzzleAttemptId" },
                unique: true);

            // Preserve historical progression while awarding XP
            // only for the first completed attempt per user, day and kind.
            migrationBuilder.Sql("""
                WITH historical_attempts AS
                (
                    SELECT
                        a."UserId",
                        a."Id" AS "PuzzleAttemptId",

                        CASE
                            WHEN EXISTS
                            (
                                SELECT 1
                                FROM "BonusPuzzleAssignments" b
                                WHERE b."PuzzleAttemptId" = a."Id"
                            )
                            THEN 'bonus'
                            ELSE 'daily'
                        END AS "Kind",

                        CASE
                            WHEN p."Rating" > 2000 THEN 50
                            WHEN p."Rating" > 1000 THEN 25
                            ELSE 0
                        END AS "DifficultyBonus",

                        a."WrongMoves",
                        a."UsedHint",
                        a."PlayedOn",
                        a."SubmittedAtUtc" AS "CreatedAtUtc"

                    FROM "PuzzleAttempts" a

                    INNER JOIN "Puzzles" p
                        ON p."Id" = a."PuzzleId"

                    WHERE a."UserId" IS NOT NULL
                ),

                ranked_attempts AS
                (
                    SELECT
                        h.*,

                        ROW_NUMBER() OVER
                        (
                            PARTITION BY
                                h."UserId",
                                h."PlayedOn",
                                h."Kind"

                            ORDER BY
                                h."CreatedAtUtc",
                                h."PuzzleAttemptId"

                        ) AS attempt_number

                    FROM historical_attempts h
                )

                INSERT INTO "ProfileProgress"
                (
                    "UserId",
                    "PuzzleAttemptId",
                    "Kind",
                    "Xp",
                    "DifficultyBonus",
                    "WrongMoves",
                    "UsedHint",
                    "PlayedOn",
                    "CreatedAtUtc"
                )

                SELECT
                    "UserId",
                    "PuzzleAttemptId",
                    "Kind",

                    100
                        + "DifficultyBonus"
                        + CASE
                            WHEN "WrongMoves" = 0 THEN 25
                            ELSE 0
                          END
                        + CASE
                            WHEN NOT "UsedHint" THEN 25
                            ELSE 0
                          END,

                    "DifficultyBonus",
                    "WrongMoves",
                    "UsedHint",
                    "PlayedOn",
                    "CreatedAtUtc"

                FROM ranked_attempts

                WHERE attempt_number = 1

                ON CONFLICT ("UserId", "PuzzleAttemptId")
                DO NOTHING;
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "ProfileProgress");
        }
    }
}
