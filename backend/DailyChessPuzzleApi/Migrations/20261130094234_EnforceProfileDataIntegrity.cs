using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DailyChessPuzzleApi.Migrations
{
    /// <inheritdoc />
    public partial class EnforceProfileDataIntegrity : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // Validate historical data before applying constraints.
            migrationBuilder.Sql("""
                DO $integrity$
                BEGIN
                    IF EXISTS (
                        SELECT 1
                        FROM "ProfileProgress"
                        WHERE "Kind" NOT IN ('daily', 'bonus')
                           OR "Xp" <= 0
                           OR "DifficultyBonus" NOT IN (0, 25, 50)
                           OR "WrongMoves" < 0
                    ) THEN
                        RAISE EXCEPTION
                            'Profile integrity: invalid profile progress records exist.';
                    END IF;

                    IF EXISTS (
                        SELECT 1
                        FROM "ProfileProgress"
                        GROUP BY "UserId", "PlayedOn", "Kind"
                        HAVING COUNT(*) > 1
                    ) THEN
                        RAISE EXCEPTION
                            'Profile integrity: duplicate daily or bonus XP records exist.';
                    END IF;

                    IF EXISTS (
                        SELECT 1
                        FROM "ProfileProgress" AS progress
                        LEFT JOIN "PuzzleAttempts" AS attempt
                            ON attempt."Id" = progress."PuzzleAttemptId"
                        WHERE attempt."Id" IS NULL
                           OR attempt."UserId"
                              IS DISTINCT FROM progress."UserId"
                    ) THEN
                        RAISE EXCEPTION
                            'Profile integrity: invalid puzzle attempt ownership exists.';
                    END IF;

                    IF EXISTS (
                        SELECT 1
                        FROM "UserAchievements"
                        WHERE "AchievementId"
                              !~ '^[a-z][a-z0-9_]*$'
                    ) THEN
                        RAISE EXCEPTION
                            'Profile integrity: invalid achievement identifiers exist.';
                    END IF;
                END;
                $integrity$;
                """);

            migrationBuilder.DropIndex(
                name: "IX_ProfileProgress_UserId_PlayedOn_Kind",
                table: "ProfileProgress");

            migrationBuilder.AddCheckConstraint(
                name: "CK_UserAchievements_AchievementId",
                table: "UserAchievements",
                sql: "\"AchievementId\" ~ '^[a-z][a-z0-9_]*$'");

            migrationBuilder.CreateIndex(
                name: "IX_ProfileProgress_UserId_PlayedOn_Kind",
                table: "ProfileProgress",
                columns: new[] { "UserId", "PlayedOn", "Kind" },
                unique: true);

            migrationBuilder.AddCheckConstraint(
                name: "CK_ProfileProgress_DifficultyBonus",
                table: "ProfileProgress",
                sql: "\"DifficultyBonus\" IN (0, 25, 50)");

            migrationBuilder.AddCheckConstraint(
                name: "CK_ProfileProgress_Kind",
                table: "ProfileProgress",
                sql: "\"Kind\" IN ('daily', 'bonus')");

            migrationBuilder.AddCheckConstraint(
                name: "CK_ProfileProgress_WrongMoves",
                table: "ProfileProgress",
                sql: "\"WrongMoves\" >= 0");

            migrationBuilder.AddCheckConstraint(
                name: "CK_ProfileProgress_Xp",
                table: "ProfileProgress",
                sql: "\"Xp\" > 0");

            // PostgreSQL-level ownership integrity.
            // UserId remains nullable for guest attempts.
            migrationBuilder.Sql("""
                ALTER TABLE "PuzzleAttempts"
                ADD CONSTRAINT "UQ_PuzzleAttempts_Id_UserId"
                UNIQUE ("Id", "UserId");

                ALTER TABLE "ProfileProgress"
                ADD CONSTRAINT "FK_ProfileProgress_AttemptOwner"
                FOREIGN KEY ("PuzzleAttemptId", "UserId")
                REFERENCES "PuzzleAttempts" ("Id", "UserId")
                ON DELETE CASCADE
                ON UPDATE NO ACTION
                DEFERRABLE INITIALLY IMMEDIATE;
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            // Remove the composite foreign key before
            // removing its referenced unique constraint.
            migrationBuilder.Sql("""
                ALTER TABLE "ProfileProgress"
                DROP CONSTRAINT "FK_ProfileProgress_AttemptOwner";

                ALTER TABLE "PuzzleAttempts"
                DROP CONSTRAINT "UQ_PuzzleAttempts_Id_UserId";
                """);

            migrationBuilder.DropCheckConstraint(
                name: "CK_UserAchievements_AchievementId",
                table: "UserAchievements");

            migrationBuilder.DropIndex(
                name: "IX_ProfileProgress_UserId_PlayedOn_Kind",
                table: "ProfileProgress");

            migrationBuilder.DropCheckConstraint(
                name: "CK_ProfileProgress_DifficultyBonus",
                table: "ProfileProgress");

            migrationBuilder.DropCheckConstraint(
                name: "CK_ProfileProgress_Kind",
                table: "ProfileProgress");

            migrationBuilder.DropCheckConstraint(
                name: "CK_ProfileProgress_WrongMoves",
                table: "ProfileProgress");

            migrationBuilder.DropCheckConstraint(
                name: "CK_ProfileProgress_Xp",
                table: "ProfileProgress");

            migrationBuilder.CreateIndex(
                name: "IX_ProfileProgress_UserId_PlayedOn_Kind",
                table: "ProfileProgress",
                columns: new[] { "UserId", "PlayedOn", "Kind" });
        }
    }
}