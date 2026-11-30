using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DailyChessPuzzleApi.Migrations
{
    /// <inheritdoc />
    public partial class OptimizeProfileHistoryIndex : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateIndex(
                name: "IX_PuzzleAttempts_UserId_SubmittedAtUtc_Id",
                table: "PuzzleAttempts",
                columns: new[] { "UserId", "SubmittedAtUtc", "Id" },
                descending: new[] { false, true, true },
                filter: "\"UserId\" IS NOT NULL");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_PuzzleAttempts_UserId_SubmittedAtUtc_Id",
                table: "PuzzleAttempts");
        }
    }
}
