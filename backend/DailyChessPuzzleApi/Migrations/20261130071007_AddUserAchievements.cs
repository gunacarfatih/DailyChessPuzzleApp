
using System;
using Microsoft.EntityFrameworkCore.Migrations;
using Npgsql.EntityFrameworkCore.PostgreSQL.Metadata;

#nullable disable

namespace DailyChessPuzzleApi.Migrations
{
    /// <inheritdoc />
    public partial class AddUserAchievements : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "UserAchievements",
                columns: table => new
                {
                    Id = table.Column<long>(
                        type: "bigint",
                        nullable: false)
                        .Annotation(
                            "Npgsql:ValueGenerationStrategy",
                            NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),

                    UserId = table.Column<int>(
                        type: "integer",
                        nullable: false),

                    AchievementId = table.Column<string>(
                        type: "character varying(64)",
                        maxLength: 64,
                        nullable: false),

                    UnlockedAtUtc = table.Column<DateTime>(
                        type: "timestamp with time zone",
                        nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey(
                        "PK_UserAchievements",
                        x => x.Id);

                    table.ForeignKey(
                        name: "FK_UserAchievements_Users_UserId",
                        column: x => x.UserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_UserAchievements_UserId_AchievementId",
                table: "UserAchievements",
                columns: new[]
                {
                    "UserId",
                    "AchievementId"
                },
                unique: true);

            // Reconstruct historical achievement unlocks
            // from immutable profile progression records.
            migrationBuilder.Sql("""
                WITH ordered_progress AS
                (
                    SELECT
                        p.*,
                        ROW_NUMBER() OVER
                        (
                            PARTITION BY p."UserId"
                            ORDER BY
                                p."CreatedAtUtc",
                                p."PuzzleAttemptId",
                                p."Id"
                        ) AS event_no
                    FROM "ProfileProgress" p
                ),

                first_daily_events AS
                (
                    SELECT
                        "UserId",
                        "PlayedOn",
                        MIN(event_no) AS first_event_no
                    FROM ordered_progress
                    WHERE "Kind" = 'daily'
                    GROUP BY
                        "UserId",
                        "PlayedOn"
                ),

                running_metrics AS
                (
                    SELECT
                        p."UserId",
                        p."CreatedAtUtc",
                        p.event_no,

                        COUNT(*) FILTER
                        (
                            WHERE p."Kind" = 'daily'
                        ) OVER history AS daily_count,

                        COUNT(*) FILTER
                        (
                            WHERE p."Kind" = 'bonus'
                        ) OVER history AS bonus_count,

                        COUNT(*) FILTER
                        (
                            WHERE p."WrongMoves" = 0
                              AND NOT p."UsedHint"
                        ) OVER history AS perfect_count,

                        COUNT(*) FILTER
                        (
                            WHERE p."DifficultyBonus" = 50
                        ) OVER history AS hard_count,

                        COUNT(*) FILTER
                        (
                            WHERE NOT p."UsedHint"
                        ) OVER history AS no_hint_count,

                        COUNT(*) FILTER
                        (
                            WHERE p."WrongMoves" = 0
                        ) OVER history AS no_wrong_count,

                        SUM(p."Xp") OVER history AS base_xp

                    FROM ordered_progress p

                    WINDOW history AS
                    (
                        PARTITION BY p."UserId"
                        ORDER BY p.event_no
                        ROWS BETWEEN UNBOUNDED PRECEDING
                                 AND CURRENT ROW
                    )
                ),

                streak_metrics AS
                (
                    SELECT
                        m.*,

                        COALESCE
                        (
                            (
                                SELECT MAX(island_length)
                                FROM
                                (
                                    SELECT
                                        COUNT(*) AS island_length
                                    FROM
                                    (
                                        SELECT
                                            d."PlayedOn"
                                            - (
                                                ROW_NUMBER() OVER
                                                (
                                                    ORDER BY d."PlayedOn"
                                                )
                                            )::integer AS island_key

                                        FROM first_daily_events d

                                        WHERE d."UserId" = m."UserId"
                                          AND d.first_event_no <= m.event_no
                                    ) daily_islands

                                    GROUP BY island_key
                                ) streak_lengths
                            ),
                            0
                        ) AS best_streak

                    FROM running_metrics m
                ),

                final_metrics AS
                (
                    SELECT
                        s.*,

                        s.daily_count
                            + s.bonus_count AS solved_count,

                        LEAST(
                            s.daily_count,
                            s.bonus_count
                        ) AS mixed_count,

                        s.base_xp
                            + CASE
                                WHEN s.best_streak >= 7
                                THEN 100
                                ELSE 0
                              END
                            + CASE
                                WHEN s.best_streak >= 30
                                THEN 500
                                ELSE 0
                              END AS total_xp

                    FROM streak_metrics s
                ),

                achievement_events AS
                (
                    SELECT
                        m."UserId",
                        m."CreatedAtUtc",
                        m.event_no,
                        a.achievement_id

                    FROM final_metrics m

                    CROSS JOIN LATERAL
                    (
                        VALUES

                        -- First solve
                        ('first_solve', m.solved_count, 1),

                        -- Daily puzzles
                        ('daily_10', m.daily_count, 10),
                        ('daily_50', m.daily_count, 50),
                        ('daily_100', m.daily_count, 100),
                        ('daily_365', m.daily_count, 365),

                        -- Streaks
                        ('streak_3', m.best_streak, 3),
                        ('streak_7', m.best_streak, 7),
                        ('streak_14', m.best_streak, 14),
                        ('streak_30', m.best_streak, 30),
                        ('streak_60', m.best_streak, 60),
                        ('streak_100', m.best_streak, 100),

                        -- Bonus puzzles
                        ('bonus_1', m.bonus_count, 1),
                        ('bonus_10', m.bonus_count, 10),
                        ('bonus_50', m.bonus_count, 50),

                        -- Perfect solutions
                        ('perfect_1', m.perfect_count, 1),
                        ('perfect_10', m.perfect_count, 10),
                        ('perfect_50', m.perfect_count, 50),

                        -- Total solutions
                        ('solves_25', m.solved_count, 25),
                        ('solves_250', m.solved_count, 250),
                        ('solves_1000', m.solved_count, 1000),

                        -- Accumulated XP
                        ('xp_500', m.total_xp, 500),
                        ('xp_2500', m.total_xp, 2500),
                        ('xp_10000', m.total_xp, 10000),
                        ('xp_50000', m.total_xp, 50000),

                        -- Hard puzzles
                        ('hard_1', m.hard_count, 1),
                        ('hard_10', m.hard_count, 10),
                        ('hard_50', m.hard_count, 50),

                        -- Hint and mistake achievements
                        ('no_hint_25', m.no_hint_count, 25),
                        ('no_wrong_25', m.no_wrong_count, 25),

                        -- Mixed progression
                        ('mixed_10', m.mixed_count, 10)

                    ) AS a
                    (
                        achievement_id,
                        current_value,
                        goal
                    )

                    WHERE a.current_value >= a.goal
                ),

                first_unlocks AS
                (
                    SELECT DISTINCT ON
                    (
                        "UserId",
                        achievement_id
                    )
                        "UserId",
                        achievement_id,
                        "CreatedAtUtc"

                    FROM achievement_events

                    ORDER BY
                        "UserId",
                        achievement_id,
                        event_no
                )

                INSERT INTO "UserAchievements"
                (
                    "UserId",
                    "AchievementId",
                    "UnlockedAtUtc"
                )
                SELECT
                    "UserId",
                    achievement_id,
                    "CreatedAtUtc"

                FROM first_unlocks

                ON CONFLICT
                (
                    "UserId",
                    "AchievementId"
                )
                DO NOTHING;
                """);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "UserAchievements");
        }
    }
}
