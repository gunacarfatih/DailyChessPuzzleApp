using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DailyChessPuzzleApi.Migrations
{
    /// <inheritdoc />
    public partial class AddRushResults : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "RushResults",
                columns: table => new
                {
                    SessionId = table.Column<Guid>(type: "uuid", nullable: false),
                    UserId = table.Column<int>(type: "integer", nullable: false),
                    CountryCode = table.Column<string>(type: "character varying(2)", maxLength: 2, nullable: true),
                    DurationSeconds = table.Column<int>(type: "integer", nullable: false),
                    Score = table.Column<int>(type: "integer", nullable: false),
                    WrongMoves = table.Column<int>(type: "integer", nullable: false),
                    CompletionReason = table.Column<int>(type: "integer", nullable: false),
                    StartedAtUtc = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
                    CompletedAtUtc = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
                    PlayedOn = table.Column<DateOnly>(type: "date", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_RushResults", x => x.SessionId);
                    table.ForeignKey(
                        name: "FK_RushResults_Users_UserId",
                        column: x => x.UserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_RushResults_DurationSeconds_CountryCode_PlayedOn_Score",
                table: "RushResults",
                columns: new[] { "DurationSeconds", "CountryCode", "PlayedOn", "Score" });

            migrationBuilder.CreateIndex(
                name: "IX_RushResults_DurationSeconds_PlayedOn_Score",
                table: "RushResults",
                columns: new[] { "DurationSeconds", "PlayedOn", "Score" });

            migrationBuilder.CreateIndex(
                name: "IX_RushResults_UserId_DurationSeconds_PlayedOn",
                table: "RushResults",
                columns: new[] { "UserId", "DurationSeconds", "PlayedOn" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "RushResults");
        }
    }
}
