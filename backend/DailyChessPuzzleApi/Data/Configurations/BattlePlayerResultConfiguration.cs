using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Battle;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class BattlePlayerResultConfiguration
    : IEntityTypeConfiguration<BattlePlayerResult>
{
    public void Configure(
        EntityTypeBuilder<BattlePlayerResult> builder)
    {
        builder.ToTable("BattlePlayerResults", table =>
        {
            table.HasCheckConstraint(
                "CK_BattlePlayerResults_Slot",
                "\"PlayerSlot\" IN (1, 2)");

            table.HasCheckConstraint(
                "CK_BattlePlayerResults_Outcome",
                "\"Outcome\" BETWEEN 1 AND 4");

            table.HasCheckConstraint(
                "CK_BattlePlayerResults_Counters",
                "\"SolvedCount\" >= 0 AND " +
                "\"SkippedCount\" >= 0 AND " +
                "\"WrongMoves\" >= 0 AND " +
                "\"CorrectMoves\" >= 0");

            table.HasCheckConstraint(
                "CK_BattlePlayerResults_Rating",
                "\"RatingBefore\" >= 0 AND " +
                "\"RatingAfter\" >= 0");

            table.HasCheckConstraint(
                "CK_BattlePlayerResults_RatingChange",
                "\"RatingAfter\" - \"RatingBefore\" = " +
                "\"RatingChange\"");

            table.HasCheckConstraint(
                "CK_BattlePlayerResults_CancelledRating",
                "\"Outcome\" <> 4 OR \"RatingChange\" = 0");
        });

        builder.HasKey(x => x.Id);

        builder.Property(x => x.Score)
            .HasPrecision(18, 4);

        builder.HasOne<BattleMatch>()
            .WithMany()
            .HasForeignKey(x => x.MatchId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasIndex(x => new
        {
            x.MatchId,
            x.PlayerSlot
        }).IsUnique();

        builder.HasIndex(x => new
        {
            x.MatchId,
            x.UserId
        })
        .IsUnique()
        .HasFilter("\"UserId\" IS NOT NULL");

        builder.HasIndex(x => new
        {
            x.UserId,
            x.CreatedAtUtc
        });
    }
}