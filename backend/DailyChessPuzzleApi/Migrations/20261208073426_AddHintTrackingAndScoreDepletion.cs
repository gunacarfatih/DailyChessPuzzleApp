using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DailyChessPuzzleApi.Migrations
{
    /// <inheritdoc />
    public partial class AddHintTrackingAndScoreDepletion : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "HintCount",
                table: "PuzzleGameSessions",
                type: "integer",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<bool>(
                name: "IsScoreDepleted",
                table: "PuzzleGameSessions",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<int>(
                name: "LastHintMoveIndex",
                table: "PuzzleGameSessions",
                type: "integer",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "HintCount",
                table: "PuzzleAttempts",
                type: "integer",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<bool>(
                name: "IsScoreDepleted",
                table: "PuzzleAttempts",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<int>(
                name: "HintCount",
                table: "BonusPuzzleAssignments",
                type: "integer",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<bool>(
                name: "IsScoreDepleted",
                table: "BonusPuzzleAssignments",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<int>(
                name: "LastHintMoveIndex",
                table: "BonusPuzzleAssignments",
                type: "integer",
                nullable: true);

            migrationBuilder.Sql("""
                UPDATE "PuzzleAttempts"
                SET "HintCount" = 1
                WHERE "UsedHint" = TRUE;

                UPDATE "PuzzleGameSessions"
                SET "HintCount" = 1
                WHERE "UsedHint" = TRUE;

                UPDATE "BonusPuzzleAssignments"
                SET "HintCount" = 1
                WHERE "UsedHint" = TRUE;
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "HintCount",
                table: "PuzzleGameSessions");

            migrationBuilder.DropColumn(
                name: "IsScoreDepleted",
                table: "PuzzleGameSessions");

            migrationBuilder.DropColumn(
                name: "LastHintMoveIndex",
                table: "PuzzleGameSessions");

            migrationBuilder.DropColumn(
                name: "HintCount",
                table: "PuzzleAttempts");

            migrationBuilder.DropColumn(
                name: "IsScoreDepleted",
                table: "PuzzleAttempts");

            migrationBuilder.DropColumn(
                name: "HintCount",
                table: "BonusPuzzleAssignments");

            migrationBuilder.DropColumn(
                name: "IsScoreDepleted",
                table: "BonusPuzzleAssignments");

            migrationBuilder.DropColumn(
                name: "LastHintMoveIndex",
                table: "BonusPuzzleAssignments");
        }
    }
}
