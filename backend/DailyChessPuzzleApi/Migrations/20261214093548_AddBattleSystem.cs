using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DailyChessPuzzleApi.Migrations
{
    /// <inheritdoc />
    public partial class AddBattleSystem : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "BattleMatches",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    Type = table.Column<int>(type: "integer", nullable: false),
                    Status = table.Column<int>(type: "integer", nullable: false),
                    DurationSeconds = table.Column<int>(type: "integer", nullable: false),
                    RatingDay = table.Column<DateOnly>(type: "date", nullable: true),
                    IsRatingApplied = table.Column<bool>(type: "boolean", nullable: false),
                    PlayerAId = table.Column<int>(type: "integer", nullable: true),
                    PlayerBId = table.Column<int>(type: "integer", nullable: true),
                    WinnerUserId = table.Column<int>(type: "integer", nullable: true),
                    CompletionReason = table.Column<int>(type: "integer", nullable: true),
                    CreatedAtUtc = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
                    StartedAtUtc = table.Column<DateTime>(type: "timestamp with time zone", nullable: true),
                    CompletedAtUtc = table.Column<DateTime>(type: "timestamp with time zone", nullable: true),
                    RematchOfId = table.Column<Guid>(type: "uuid", nullable: true),
                    Version = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_BattleMatches", x => x.Id);
                    table.CheckConstraint("CK_BattleMatches_CancelledWinner", "\"Status\" <> 4 OR \"WinnerUserId\" IS NULL");
                    table.CheckConstraint("CK_BattleMatches_CompletionReason", "\"CompletionReason\" IS NULL OR \"CompletionReason\" BETWEEN 1 AND 6");
                    table.CheckConstraint("CK_BattleMatches_CompletionTime", "\"CompletedAtUtc\" IS NULL OR \"CompletedAtUtc\" >= COALESCE(\"StartedAtUtc\", \"CreatedAtUtc\")");
                    table.CheckConstraint("CK_BattleMatches_DifferentPlayers", "\"PlayerAId\" IS NULL OR \"PlayerBId\" IS NULL OR \"PlayerAId\" <> \"PlayerBId\"");
                    table.CheckConstraint("CK_BattleMatches_Duration", "\"DurationSeconds\" IN (180, 300)");
                    table.CheckConstraint("CK_BattleMatches_StartTime", "\"StartedAtUtc\" IS NULL OR \"StartedAtUtc\" >= \"CreatedAtUtc\"");
                    table.CheckConstraint("CK_BattleMatches_Status", "\"Status\" BETWEEN 1 AND 4");
                    table.CheckConstraint("CK_BattleMatches_TerminalState", "(\"Status\" IN (3, 4) AND \"CompletedAtUtc\" IS NOT NULL AND \"CompletionReason\" IS NOT NULL) OR (\"Status\" IN (1, 2) AND \"CompletedAtUtc\" IS NULL AND \"CompletionReason\" IS NULL)");
                    table.CheckConstraint("CK_BattleMatches_Type", "\"Type\" IN (1, 2, 3)");
                    table.CheckConstraint("CK_BattleMatches_Version", "\"Version\" >= 0");
                    table.CheckConstraint("CK_BattleMatches_Winner", "\"WinnerUserId\" IS NULL OR \"WinnerUserId\" IS NOT DISTINCT FROM \"PlayerAId\" OR \"WinnerUserId\" IS NOT DISTINCT FROM \"PlayerBId\"");
                    table.ForeignKey(
                        name: "FK_BattleMatches_BattleMatches_RematchOfId",
                        column: x => x.RematchOfId,
                        principalTable: "BattleMatches",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.SetNull);
                    table.ForeignKey(
                        name: "FK_BattleMatches_Users_PlayerAId",
                        column: x => x.PlayerAId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.SetNull);
                    table.ForeignKey(
                        name: "FK_BattleMatches_Users_PlayerBId",
                        column: x => x.PlayerBId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.SetNull);
                    table.ForeignKey(
                        name: "FK_BattleMatches_Users_WinnerUserId",
                        column: x => x.WinnerUserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.SetNull);
                });

            migrationBuilder.CreateTable(
                name: "BattlePlayerProfiles",
                columns: table => new
                {
                    UserId = table.Column<int>(type: "integer", nullable: false),
                    Rating = table.Column<int>(type: "integer", nullable: false),
                    PeakRating = table.Column<int>(type: "integer", nullable: false),
                    RankedWins = table.Column<int>(type: "integer", nullable: false),
                    RankedLosses = table.Column<int>(type: "integer", nullable: false),
                    RankedDraws = table.Column<int>(type: "integer", nullable: false),
                    RankedFriendlyWins = table.Column<int>(type: "integer", nullable: false),
                    RankedFriendlyLosses = table.Column<int>(type: "integer", nullable: false),
                    RankedFriendlyDraws = table.Column<int>(type: "integer", nullable: false),
                    FriendlyWins = table.Column<int>(type: "integer", nullable: false),
                    FriendlyLosses = table.Column<int>(type: "integer", nullable: false),
                    FriendlyDraws = table.Column<int>(type: "integer", nullable: false),
                    CurrentWinStreak = table.Column<int>(type: "integer", nullable: false),
                    BestWinStreak = table.Column<int>(type: "integer", nullable: false),
                    TotalSolvedPuzzles = table.Column<long>(type: "bigint", nullable: false),
                    TotalSkippedPuzzles = table.Column<long>(type: "bigint", nullable: false),
                    TotalWrongMoves = table.Column<long>(type: "bigint", nullable: false),
                    TotalCorrectMoves = table.Column<long>(type: "bigint", nullable: false),
                    CreatedAtUtc = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
                    UpdatedAtUtc = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
                    Version = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_BattlePlayerProfiles", x => x.UserId);
                    table.CheckConstraint("CK_BattlePlayerProfiles_FriendlyCounters", "\"FriendlyWins\" >= 0 AND \"FriendlyLosses\" >= 0 AND \"FriendlyDraws\" >= 0");
                    table.CheckConstraint("CK_BattlePlayerProfiles_PuzzleCounters", "\"TotalSolvedPuzzles\" >= 0 AND \"TotalSkippedPuzzles\" >= 0 AND \"TotalWrongMoves\" >= 0 AND \"TotalCorrectMoves\" >= 0");
                    table.CheckConstraint("CK_BattlePlayerProfiles_RankedCounters", "\"RankedWins\" >= 0 AND \"RankedLosses\" >= 0 AND \"RankedDraws\" >= 0");
                    table.CheckConstraint("CK_BattlePlayerProfiles_RankedFriendlyCounters", "\"RankedFriendlyWins\" >= 0 AND \"RankedFriendlyLosses\" >= 0 AND \"RankedFriendlyDraws\" >= 0");
                    table.CheckConstraint("CK_BattlePlayerProfiles_Rating", "\"Rating\" >= 0 AND \"PeakRating\" >= \"Rating\"");
                    table.CheckConstraint("CK_BattlePlayerProfiles_Streaks", "\"CurrentWinStreak\" >= 0 AND \"BestWinStreak\" >= \"CurrentWinStreak\"");
                    table.CheckConstraint("CK_BattlePlayerProfiles_Version", "\"Version\" >= 0");
                    table.ForeignKey(
                        name: "FK_BattlePlayerProfiles_Users_UserId",
                        column: x => x.UserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "BattleInvitations",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    SenderId = table.Column<int>(type: "integer", nullable: true),
                    RecipientId = table.Column<int>(type: "integer", nullable: true),
                    ConversationId = table.Column<Guid>(type: "uuid", nullable: true),
                    MatchId = table.Column<Guid>(type: "uuid", nullable: true),
                    RematchOfId = table.Column<Guid>(type: "uuid", nullable: true),
                    DurationSeconds = table.Column<int>(type: "integer", nullable: false),
                    MatchType = table.Column<int>(type: "integer", nullable: false),
                    Status = table.Column<int>(type: "integer", nullable: false),
                    CreatedAtUtc = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
                    ExpiresAtUtc = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
                    RespondedAtUtc = table.Column<DateTime>(type: "timestamp with time zone", nullable: true),
                    Version = table.Column<long>(type: "bigint", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_BattleInvitations", x => x.Id);
                    table.CheckConstraint("CK_BattleInvitations_AcceptedMatch", "\"Status\" <> 2 OR \"MatchId\" IS NOT NULL");
                    table.CheckConstraint("CK_BattleInvitations_DifferentUsers", "\"SenderId\" IS NULL OR \"RecipientId\" IS NULL OR \"SenderId\" <> \"RecipientId\"");
                    table.CheckConstraint("CK_BattleInvitations_Duration", "\"DurationSeconds\" IN (180, 300)");
                    table.CheckConstraint("CK_BattleInvitations_Expiration", "\"ExpiresAtUtc\" > \"CreatedAtUtc\"");
                    table.CheckConstraint("CK_BattleInvitations_MatchType", "\"MatchType\" IN (2, 3)");
                    table.CheckConstraint("CK_BattleInvitations_Pending", "(\"Status\" = 1 AND \"SenderId\" IS NOT NULL AND \"RecipientId\" IS NOT NULL AND \"RespondedAtUtc\" IS NULL AND \"MatchId\" IS NULL) OR (\"Status\" <> 1 AND \"RespondedAtUtc\" IS NOT NULL)");
                    table.CheckConstraint("CK_BattleInvitations_ResponseTime", "\"RespondedAtUtc\" IS NULL OR \"RespondedAtUtc\" >= \"CreatedAtUtc\"");
                    table.CheckConstraint("CK_BattleInvitations_Status", "\"Status\" BETWEEN 1 AND 5");
                    table.CheckConstraint("CK_BattleInvitations_Version", "\"Version\" >= 0");
                    table.ForeignKey(
                        name: "FK_BattleInvitations_BattleMatches_MatchId",
                        column: x => x.MatchId,
                        principalTable: "BattleMatches",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_BattleInvitations_BattleMatches_RematchOfId",
                        column: x => x.RematchOfId,
                        principalTable: "BattleMatches",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.SetNull);
                    table.ForeignKey(
                        name: "FK_BattleInvitations_Conversations_ConversationId",
                        column: x => x.ConversationId,
                        principalTable: "Conversations",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.SetNull);
                    table.ForeignKey(
                        name: "FK_BattleInvitations_Users_RecipientId",
                        column: x => x.RecipientId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.SetNull);
                    table.ForeignKey(
                        name: "FK_BattleInvitations_Users_SenderId",
                        column: x => x.SenderId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.SetNull);
                });

            migrationBuilder.CreateTable(
                name: "BattlePlayerResults",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    MatchId = table.Column<Guid>(type: "uuid", nullable: false),
                    UserId = table.Column<int>(type: "integer", nullable: true),
                    PlayerSlot = table.Column<int>(type: "integer", nullable: false),
                    Outcome = table.Column<int>(type: "integer", nullable: false),
                    Score = table.Column<decimal>(type: "numeric(18,4)", precision: 18, scale: 4, nullable: false),
                    SolvedCount = table.Column<int>(type: "integer", nullable: false),
                    SkippedCount = table.Column<int>(type: "integer", nullable: false),
                    WrongMoves = table.Column<int>(type: "integer", nullable: false),
                    CorrectMoves = table.Column<int>(type: "integer", nullable: false),
                    RatingBefore = table.Column<int>(type: "integer", nullable: false),
                    RatingAfter = table.Column<int>(type: "integer", nullable: false),
                    RatingChange = table.Column<int>(type: "integer", nullable: false),
                    IsForfeit = table.Column<bool>(type: "boolean", nullable: false),
                    CreatedAtUtc = table.Column<DateTime>(type: "timestamp with time zone", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_BattlePlayerResults", x => x.Id);
                    table.CheckConstraint("CK_BattlePlayerResults_CancelledRating", "\"Outcome\" <> 4 OR \"RatingChange\" = 0");
                    table.CheckConstraint("CK_BattlePlayerResults_Counters", "\"SolvedCount\" >= 0 AND \"SkippedCount\" >= 0 AND \"WrongMoves\" >= 0 AND \"CorrectMoves\" >= 0");
                    table.CheckConstraint("CK_BattlePlayerResults_Outcome", "\"Outcome\" BETWEEN 1 AND 4");
                    table.CheckConstraint("CK_BattlePlayerResults_Rating", "\"RatingBefore\" >= 0 AND \"RatingAfter\" >= 0");
                    table.CheckConstraint("CK_BattlePlayerResults_RatingChange", "\"RatingAfter\" - \"RatingBefore\" = \"RatingChange\"");
                    table.CheckConstraint("CK_BattlePlayerResults_Slot", "\"PlayerSlot\" IN (1, 2)");
                    table.ForeignKey(
                        name: "FK_BattlePlayerResults_BattleMatches_MatchId",
                        column: x => x.MatchId,
                        principalTable: "BattleMatches",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_BattlePlayerResults_Users_UserId",
                        column: x => x.UserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.SetNull);
                });

            migrationBuilder.CreateIndex(
                name: "IX_BattleInvitations_ConversationId",
                table: "BattleInvitations",
                column: "ConversationId");

            migrationBuilder.CreateIndex(
                name: "IX_BattleInvitations_MatchId",
                table: "BattleInvitations",
                column: "MatchId",
                unique: true,
                filter: "\"MatchId\" IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "IX_BattleInvitations_RecipientId_Status_ExpiresAtUtc",
                table: "BattleInvitations",
                columns: new[] { "RecipientId", "Status", "ExpiresAtUtc" });

            migrationBuilder.CreateIndex(
                name: "IX_BattleInvitations_RematchOfId",
                table: "BattleInvitations",
                column: "RematchOfId");

            migrationBuilder.CreateIndex(
                name: "IX_BattleInvitations_SenderId",
                table: "BattleInvitations",
                column: "SenderId",
                unique: true,
                filter: "\"Status\" = 1 AND \"SenderId\" IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "IX_BattleInvitations_Status_ExpiresAtUtc",
                table: "BattleInvitations",
                columns: new[] { "Status", "ExpiresAtUtc" });

            migrationBuilder.CreateIndex(
                name: "IX_BattleMatches_PlayerAId_CompletedAtUtc",
                table: "BattleMatches",
                columns: new[] { "PlayerAId", "CompletedAtUtc" });

            migrationBuilder.CreateIndex(
                name: "IX_BattleMatches_PlayerAId_PlayerBId_RatingDay_Type_Status",
                table: "BattleMatches",
                columns: new[] { "PlayerAId", "PlayerBId", "RatingDay", "Type", "Status" });

            migrationBuilder.CreateIndex(
                name: "IX_BattleMatches_PlayerBId_CompletedAtUtc",
                table: "BattleMatches",
                columns: new[] { "PlayerBId", "CompletedAtUtc" });

            migrationBuilder.CreateIndex(
                name: "IX_BattleMatches_PlayerBId_PlayerAId_RatingDay_Type_Status",
                table: "BattleMatches",
                columns: new[] { "PlayerBId", "PlayerAId", "RatingDay", "Type", "Status" });

            migrationBuilder.CreateIndex(
                name: "IX_BattleMatches_RematchOfId",
                table: "BattleMatches",
                column: "RematchOfId");

            migrationBuilder.CreateIndex(
                name: "IX_BattleMatches_Status_CreatedAtUtc",
                table: "BattleMatches",
                columns: new[] { "Status", "CreatedAtUtc" });

            migrationBuilder.CreateIndex(
                name: "IX_BattleMatches_Type_DurationSeconds_CompletedAtUtc",
                table: "BattleMatches",
                columns: new[] { "Type", "DurationSeconds", "CompletedAtUtc" });

            migrationBuilder.CreateIndex(
                name: "IX_BattleMatches_WinnerUserId",
                table: "BattleMatches",
                column: "WinnerUserId");

            migrationBuilder.CreateIndex(
                name: "IX_BattlePlayerResults_MatchId_PlayerSlot",
                table: "BattlePlayerResults",
                columns: new[] { "MatchId", "PlayerSlot" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_BattlePlayerResults_MatchId_UserId",
                table: "BattlePlayerResults",
                columns: new[] { "MatchId", "UserId" },
                unique: true,
                filter: "\"UserId\" IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "IX_BattlePlayerResults_UserId_CreatedAtUtc",
                table: "BattlePlayerResults",
                columns: new[] { "UserId", "CreatedAtUtc" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "BattleInvitations");

            migrationBuilder.DropTable(
                name: "BattlePlayerProfiles");

            migrationBuilder.DropTable(
                name: "BattlePlayerResults");

            migrationBuilder.DropTable(
                name: "BattleMatches");
        }
    }
}
