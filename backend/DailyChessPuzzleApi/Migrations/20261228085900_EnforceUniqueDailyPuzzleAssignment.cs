using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DailyChessPuzzleApi.Migrations
{
    /// <inheritdoc />
    public partial class EnforceUniqueDailyPuzzleAssignment : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_DailyPuzzles_PuzzleId",
                table: "DailyPuzzles");

            migrationBuilder.CreateIndex(
                name: "IX_DailyPuzzles_PuzzleId",
                table: "DailyPuzzles",
                column: "PuzzleId",
                unique: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_DailyPuzzles_PuzzleId",
                table: "DailyPuzzles");

            migrationBuilder.CreateIndex(
                name: "IX_DailyPuzzles_PuzzleId",
                table: "DailyPuzzles",
                column: "PuzzleId");
        }
    }
}
