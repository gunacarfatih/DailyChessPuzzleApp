using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations
{
    public sealed class UserStreakConfiguration
        : IEntityTypeConfiguration<UserStreak>
    {
        public void Configure(EntityTypeBuilder<UserStreak> entity)
        {
                        entity.HasKey(x => x.UserId);

                        entity.Property(x => x.UserId)
                            .ValueGeneratedNever();

                        entity.Property(x => x.CurrentStreak)
                            .IsRequired()
                            .HasDefaultValue(0);

                        entity.Property(x => x.BestStreak)
                            .IsRequired()
                            .HasDefaultValue(0);

                        entity.Property(x => x.LastSolvedOn)
                            .HasColumnType("date");

                        entity.Property(x => x.SevenDayRewardedAtUtc)
                            .HasColumnType("timestamp with time zone");

                        entity.Property(x => x.ThirtyDayRewardedAtUtc)
                            .HasColumnType("timestamp with time zone");

                        entity.Property(x => x.UpdatedAtUtc)
                            .HasColumnType("timestamp with time zone")
                            .IsRequired();

                        entity.HasOne(x => x.User)
                            .WithOne()
                            .HasForeignKey<UserStreak>(x => x.UserId)
                            .OnDelete(DeleteBehavior.Cascade);

                        entity.ToTable("UserStreaks", table =>
                        {
                            table.HasCheckConstraint(
                                "CK_UserStreaks_CurrentStreak",
                                "\"CurrentStreak\" >= 0");

                            table.HasCheckConstraint(
                                "CK_UserStreaks_BestStreak",
                                "\"BestStreak\" >= \"CurrentStreak\"");

                            table.HasCheckConstraint(
                                "CK_UserStreaks_LastSolvedOn",
                                """
                ("CurrentStreak" = 0 AND "LastSolvedOn" IS NULL)
                OR
                ("CurrentStreak" > 0 AND "LastSolvedOn" IS NOT NULL)
                """);

                            table.HasCheckConstraint(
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

                            table.HasCheckConstraint(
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
                        });
        }
    }
}
