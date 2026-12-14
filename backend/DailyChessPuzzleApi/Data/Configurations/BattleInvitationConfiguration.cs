using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class BattleInvitationConfiguration
    : IEntityTypeConfiguration<BattleInvitation>
{
    public void Configure(
        EntityTypeBuilder<BattleInvitation> builder)
    {
        builder.ToTable("BattleInvitations", table =>
        {
            table.HasCheckConstraint(
                "CK_BattleInvitations_MatchType",
                "\"MatchType\" IN (2, 3)");

            table.HasCheckConstraint(
                "CK_BattleInvitations_Duration",
                "\"DurationSeconds\" IN (180, 300)");

            table.HasCheckConstraint(
                "CK_BattleInvitations_Status",
                "\"Status\" BETWEEN 1 AND 5");

            table.HasCheckConstraint(
                "CK_BattleInvitations_DifferentUsers",
                "\"SenderId\" IS NULL OR " +
                "\"RecipientId\" IS NULL OR " +
                "\"SenderId\" <> \"RecipientId\"");

            table.HasCheckConstraint(
                "CK_BattleInvitations_Expiration",
                "\"ExpiresAtUtc\" > \"CreatedAtUtc\"");

            table.HasCheckConstraint(
                "CK_BattleInvitations_ResponseTime",
                "\"RespondedAtUtc\" IS NULL OR " +
                "\"RespondedAtUtc\" >= \"CreatedAtUtc\"");

            table.HasCheckConstraint(
                "CK_BattleInvitations_Pending",
                "(\"Status\" = 1 AND " +
                "\"SenderId\" IS NOT NULL AND " +
                "\"RecipientId\" IS NOT NULL AND " +
                "\"RespondedAtUtc\" IS NULL AND " +
                "\"MatchId\" IS NULL) OR " +
                "(\"Status\" <> 1 AND " +
                "\"RespondedAtUtc\" IS NOT NULL)");

            table.HasCheckConstraint(
                "CK_BattleInvitations_AcceptedMatch",
                "\"Status\" <> 2 OR \"MatchId\" IS NOT NULL");

            table.HasCheckConstraint(
                "CK_BattleInvitations_Version",
                "\"Version\" >= 0");
        });

        builder.HasKey(x => x.Id);

        builder.Property(x => x.Version)
            .IsConcurrencyToken();

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.SenderId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.RecipientId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasOne<Conversation>()
            .WithMany()
            .HasForeignKey(x => x.ConversationId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasOne<BattleMatch>()
            .WithMany()
            .HasForeignKey(x => x.MatchId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasOne<BattleMatch>()
            .WithMany()
            .HasForeignKey(x => x.RematchOfId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasIndex(x => x.SenderId)
            .IsUnique()
            .HasFilter(
                "\"Status\" = 1 AND \"SenderId\" IS NOT NULL");

        builder.HasIndex(x => x.MatchId)
            .IsUnique()
            .HasFilter("\"MatchId\" IS NOT NULL");

        builder.HasIndex(x => new
        {
            x.RecipientId,
            x.Status,
            x.ExpiresAtUtc
        });

        builder.HasIndex(x => new
        {
            x.Status,
            x.ExpiresAtUtc
        });
    }
}