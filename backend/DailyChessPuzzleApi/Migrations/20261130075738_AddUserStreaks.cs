
using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DailyChessPuzzleApi.Migrations
{
    /// <inheritdoc />
    public partial class AddUserStreaks : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "UserStreaks",
                columns: table => new
                {
                    UserId = table.Column<int>(
                        type: "integer",
                        nullable: false),

                    CurrentStreak = table.Column<int>(
                        type: "integer",
                        nullable: false,
                        defaultValue: 0),

                    BestStreak = table.Column<int>(
                        type: "integer",
                        nullable: false,
                        defaultValue: 0),

                    LastSolvedOn = table.Column<DateOnly>(
                        type: "date",
                        nullable: true),

                    SevenDayRewardedAtUtc = table.Column<DateTime>(
                        type: "timestamp with time zone",
                        nullable: true),

                    ThirtyDayRewardedAtUtc = table.Column<DateTime>(
                        type: "timestamp with time zone",
                        nullable: true),

                    UpdatedAtUtc = table.Column<DateTime>(
                        type: "timestamp with time zone",
                        nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey(
                        "PK_UserStreaks",
                        x => x.UserId);

                    table.CheckConstraint(
                        "CK_UserStreaks_BestStreak",
                        "\"BestStreak\" >= \"CurrentStreak\"");

                    table.CheckConstraint(
                        "CK_UserStreaks_CurrentStreak",
                        "\"CurrentStreak\" >= 0");

                    table.CheckConstraint(
                        "CK_UserStreaks_LastSolvedOn",
                        """
                        ("CurrentStreak" = 0 AND "LastSolvedOn" IS NULL)
                        OR
                        ("CurrentStreak" > 0 AND "LastSolvedOn" IS NOT NULL)
                        """);

                    table.CheckConstraint(
                        "CK_UserStreaks_SevenDayReward",
                        """
                        (
                            "BestStreak" < 7
                            AND "SevenDayRewardedAtUtc" IS NULL
                        )
                        OR
                        (
                            "BestStreak" >= 7
                            AND "SevenDayRewardedAtUtc" IS NOT NULL
                        )
                        """);

                    table.CheckConstraint(
                        "CK_UserStreaks_ThirtyDayReward",
                        """
                        (
                            "BestStreak" < 30
                            AND "ThirtyDayRewardedAtUtc" IS NULL
                        )
                        OR
                        (
                            "BestStreak" >= 30
                            AND "ThirtyDayRewardedAtUtc" IS NOT NULL
                            AND "SevenDayRewardedAtUtc" IS NOT NULL
                            AND "ThirtyDayRewardedAtUtc" >= "SevenDayRewardedAtUtc"
                        )
                        """);

                    table.ForeignKey(
                        name: "FK_UserStreaks_Users_UserId",
                        column: x => x.UserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            // Backfill persistent streaks and milestone rewards.
            migrationBuilder.Sql(
                """
                WITH daily_events AS
                (
                    SELECT
                        p."UserId",
                        p."PlayedOn",
                        p."CreatedAtUtc",
                        p."PuzzleAttemptId",
                        p."Id",
                        ROW_NUMBER() OVER
                        (
                            PARTITION BY
                                p."UserId",
                                p."PlayedOn"
                            ORDER BY
                                p."CreatedAtUtc",
                                p."PuzzleAttemptId",
                                p."Id"
                        ) AS date_event_number
                    FROM "ProfileProgress" p
                    WHERE p."Kind" = 'daily'
                      AND p."PlayedOn" <=
                          (CURRENT_TIMESTAMP AT TIME ZONE 'UTC')::date
                ),
                unique_days AS
                (
                    SELECT
                        "UserId",
                        "PlayedOn",
                        "CreatedAtUtc",
                        "PuzzleAttemptId",
                        "Id"
                    FROM daily_events
                    WHERE date_event_number = 1
                ),
                numbered_days AS
                (
                    SELECT
                        "UserId",
                        "PlayedOn",
                        "CreatedAtUtc",
                        "PuzzleAttemptId",
                        "Id",
                        "PlayedOn" -
                        (
                            ROW_NUMBER() OVER
                            (
                                PARTITION BY "UserId"
                                ORDER BY "PlayedOn"
                            )
                        )::integer AS island_key
                    FROM unique_days
                ),
                streak_islands AS
                (
                    SELECT
                        "UserId",
                        island_key,
                        COUNT(*)::integer AS streak_length,
                        MAX("PlayedOn") AS last_solved_on
                    FROM numbered_days
                    GROUP BY
                        "UserId",
                        island_key
                ),
                streak_summary AS
                (
                    SELECT
                        "UserId",
                        MAX(streak_length) AS best_streak,
                        MAX(last_solved_on) AS last_solved_on
                    FROM streak_islands
                    GROUP BY "UserId"
                ),
                latest_streak AS
                (
                    SELECT
                        s."UserId",
                        i.streak_length AS current_streak,
                        s.best_streak,
                        s.last_solved_on
                    FROM streak_summary s
                    INNER JOIN streak_islands i
                        ON i."UserId" = s."UserId"
                       AND i.last_solved_on = s.last_solved_on
                ),
                milestone_windows AS
                (
                    SELECT
                        "UserId",
                        "PlayedOn",

                        COUNT(*) OVER seven_days
                            AS seven_day_count,

                        MAX("CreatedAtUtc") OVER seven_days
                            AS seven_day_rewarded_at,

                        COUNT(*) OVER thirty_days
                            AS thirty_day_count,

                        MAX("CreatedAtUtc") OVER thirty_days
                            AS thirty_day_rewarded_at

                    FROM numbered_days

                    WINDOW
                        seven_days AS
                        (
                            PARTITION BY
                                "UserId",
                                island_key
                            ORDER BY "PlayedOn"
                            ROWS BETWEEN
                                6 PRECEDING AND CURRENT ROW
                        ),
                        thirty_days AS
                        (
                            PARTITION BY
                                "UserId",
                                island_key
                            ORDER BY "PlayedOn"
                            ROWS BETWEEN
                                29 PRECEDING AND CURRENT ROW
                        )
                ),
                milestone_rewards AS
                (
                    SELECT
                        "UserId",

                        MIN(seven_day_rewarded_at)
                            FILTER (WHERE seven_day_count = 7)
                            AS seven_day_rewarded_at,

                        MIN(thirty_day_rewarded_at)
                            FILTER (WHERE thirty_day_count = 30)
                            AS thirty_day_rewarded_at

                    FROM milestone_windows
                    GROUP BY "UserId"
                )
                INSERT INTO "UserStreaks"
                (
                    "UserId",
                    "CurrentStreak",
                    "BestStreak",
                    "LastSolvedOn",
                    "SevenDayRewardedAtUtc",
                    "ThirtyDayRewardedAtUtc",
                    "UpdatedAtUtc"
                )
                SELECT
                    s."UserId",
                    s.current_streak,
                    s.best_streak,
                    s.last_solved_on,
                    r.seven_day_rewarded_at,
                    r.thirty_day_rewarded_at,
                    CURRENT_TIMESTAMP
                FROM latest_streak s
                LEFT JOIN milestone_rewards r
                    ON r."UserId" = s."UserId";
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "UserStreaks");
        }
    }
}
