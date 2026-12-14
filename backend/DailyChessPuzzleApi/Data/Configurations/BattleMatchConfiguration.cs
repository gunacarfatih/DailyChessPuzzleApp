using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Battle;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class BattleMatchConfiguration
    : IEntityTypeConfiguration<BattleMatch>
{
    public void Configure(
        EntityTypeBuilder<BattleMatch> builder)
    {
        builder.ToTable("BattleMatches", table =>
        {
            table.HasCheckConstraint(
                "CK_BattleMatches_Type",
                "\"Type\" IN (1, 2, 3)");

            table.HasCheckConstraint(
                "CK_BattleMatches_Status",
                "\"Status\" BETWEEN 1 AND 4");

            table.HasCheckConstraint(
                "CK_BattleMatches_Duration",
                "\"DurationSeconds\" IN (180, 300)");

            table.HasCheckConstraint(
                "CK_BattleMatches_DifferentPlayers",
                "\"PlayerAId\" IS NULL OR " +
                "\"PlayerBId\" IS NULL OR " +
                "\"PlayerAId\" <> \"PlayerBId\"");

            table.HasCheckConstraint(
                "CK_BattleMatches_Winner",
                "\"WinnerUserId\" IS NULL OR " +
                "\"WinnerUserId\" IS NOT DISTINCT FROM \"PlayerAId\" OR " +
                "\"WinnerUserId\" IS NOT DISTINCT FROM \"PlayerBId\"");

            table.HasCheckConstraint(
                "CK_BattleMatches_Version",
                "\"Version\" >= 0");

            table.HasCheckConstraint(
                "CK_BattleMatches_CompletionReason",
                "\"CompletionReason\" IS NULL OR " +
                "\"CompletionReason\" BETWEEN 1 AND 6");

            table.HasCheckConstraint(
                "CK_BattleMatches_StartTime",
                "\"StartedAtUtc\" IS NULL OR " +
                "\"StartedAtUtc\" >= \"CreatedAtUtc\"");

            table.HasCheckConstraint(
                "CK_BattleMatches_CompletionTime",
                "\"CompletedAtUtc\" IS NULL OR " +
                "\"CompletedAtUtc\" >= COALESCE(" +
                "\"StartedAtUtc\", \"CreatedAtUtc\")");

            table.HasCheckConstraint(
                "CK_BattleMatches_TerminalState",
                "(\"Status\" IN (3, 4) AND " +
                "\"CompletedAtUtc\" IS NOT NULL AND " +
                "\"CompletionReason\" IS NOT NULL) OR " +
                "(\"Status\" IN (1, 2) AND " +
                "\"CompletedAtUtc\" IS NULL AND " +
                "\"CompletionReason\" IS NULL)");

            table.HasCheckConstraint(
                "CK_BattleMatches_CancelledWinner",
                "\"Status\" <> 4 OR \"WinnerUserId\" IS NULL");
        });

        builder.HasKey(x => x.Id);

        builder.HasIndex(x => new
        {
            x.PlayerAId,
            x.PlayerBId,
            x.RatingDay,
            x.Type,
            x.Status
        });

        builder.HasIndex(x => new
        {
            x.PlayerBId,
            x.PlayerAId,
            x.RatingDay,
            x.Type,
            x.Status
        });

        builder.Property(x => x.Version)
            .IsConcurrencyToken();

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.PlayerAId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.PlayerBId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.WinnerUserId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasOne<BattleMatch>()
            .WithMany()
            .HasForeignKey(x => x.RematchOfId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasIndex(x => new
        {
            x.PlayerAId,
            x.CompletedAtUtc
        });

        builder.HasIndex(x => new
        {
            x.PlayerBId,
            x.CompletedAtUtc
        });

        builder.HasIndex(x => new
        {
            x.Status,
            x.CreatedAtUtc
        });

        builder.HasIndex(x => new
        {
            x.Type,
            x.DurationSeconds,
            x.CompletedAtUtc
        });
    }
}