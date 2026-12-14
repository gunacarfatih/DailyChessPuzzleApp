using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class MessageRequestConfiguration
    : IEntityTypeConfiguration<MessageRequest>
{
    public void Configure(
        EntityTypeBuilder<MessageRequest> builder)
    {
        builder.ToTable("MessageRequests", table =>
        {
            table.HasCheckConstraint(
                "CK_MessageRequests_DifferentUsers",
                "\"SenderId\" <> \"RecipientId\"");

            table.HasCheckConstraint(
                "CK_MessageRequests_Status",
                "\"Status\" BETWEEN 1 AND 4");

            table.HasCheckConstraint(
                "CK_MessageRequests_Response",
                "(\"Status\" = 1 AND \"RespondedAtUtc\" IS NULL) OR " +
                "(\"Status\" <> 1 AND \"RespondedAtUtc\" IS NOT NULL)");

            table.HasCheckConstraint(
                "CK_MessageRequests_PendingParticipants",
                "\"Status\" <> 1 OR " +
                "(\"SenderId\" IS NOT NULL AND \"RecipientId\" IS NOT NULL)");
        });

        builder.HasKey(x => x.Id);

        builder.Property(x => x.Status)
            .HasConversion<int>();

        builder.HasOne<Conversation>()
            .WithMany()
            .HasForeignKey(x => x.ConversationId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.SenderId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.RecipientId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasIndex(x => x.ConversationId)
            .IsUnique()
            .HasFilter("\"Status\" = 1");

        builder.HasIndex(x => new
        {
            x.RecipientId,
            x.Status,
            x.CreatedAtUtc
        });

        builder.HasIndex(x => new
        {
            x.SenderId,
            x.Status,
            x.CreatedAtUtc
        });
    }
}