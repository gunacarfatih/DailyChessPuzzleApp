using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Battle;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class BattlePlayerProfileConfiguration
    : IEntityTypeConfiguration<BattlePlayerProfile>
{
    public void Configure(
        EntityTypeBuilder<BattlePlayerProfile> builder)
    {
        builder.ToTable("BattlePlayerProfiles", table =>
        {
            table.HasCheckConstraint(
                "CK_BattlePlayerProfiles_Rating",
                "\"Rating\" >= 0 AND " +
                "\"PeakRating\" >= \"Rating\"");

            table.HasCheckConstraint(
                "CK_BattlePlayerProfiles_RankedCounters",
                "\"RankedWins\" >= 0 AND " +
                "\"RankedLosses\" >= 0 AND " +
                "\"RankedDraws\" >= 0");

            table.HasCheckConstraint(
                "CK_BattlePlayerProfiles_RankedFriendlyCounters",
                "\"RankedFriendlyWins\" >= 0 AND " +
                "\"RankedFriendlyLosses\" >= 0 AND " +
                "\"RankedFriendlyDraws\" >= 0");

            table.HasCheckConstraint(
                "CK_BattlePlayerProfiles_FriendlyCounters",
                "\"FriendlyWins\" >= 0 AND " +
                "\"FriendlyLosses\" >= 0 AND " +
                "\"FriendlyDraws\" >= 0");

            table.HasCheckConstraint(
                "CK_BattlePlayerProfiles_Streaks",
                "\"CurrentWinStreak\" >= 0 AND " +
                "\"BestWinStreak\" >= \"CurrentWinStreak\"");

            table.HasCheckConstraint(
                "CK_BattlePlayerProfiles_PuzzleCounters",
                "\"TotalSolvedPuzzles\" >= 0 AND " +
                "\"TotalSkippedPuzzles\" >= 0 AND " +
                "\"TotalWrongMoves\" >= 0 AND " +
                "\"TotalCorrectMoves\" >= 0");

            table.HasCheckConstraint(
                "CK_BattlePlayerProfiles_Version",
                "\"Version\" >= 0");
        });

        builder.HasKey(x => x.UserId);

        builder.Property(x => x.Version)
            .IsConcurrencyToken();

        builder.HasOne<User>()
            .WithOne()
            .HasForeignKey<BattlePlayerProfile>(
                x => x.UserId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}