using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class ConversationConfiguration
    : IEntityTypeConfiguration<Conversation>
{
    public void Configure(EntityTypeBuilder<Conversation> builder)
    {
        builder.ToTable("Conversations", table =>
        {
            table.HasCheckConstraint(
                "CK_Conversations_UserPair",
                "\"UserAId\" IS NULL OR \"UserBId\" IS NULL OR \"UserAId\" < \"UserBId\"");

            table.HasCheckConstraint(
                "CK_Conversations_Status",
                "\"Status\" BETWEEN 1 AND 4");

            table.HasCheckConstraint(
                "CK_Conversations_Sequence",
                "\"LastMessageSequence\" >= 0");

            table.HasCheckConstraint(
                "CK_Conversations_DeletedParticipant",
                "\"Status\" = 4 OR (\"UserAId\" IS NOT NULL AND \"UserBId\" IS NOT NULL)");
        });

        builder.HasKey(x => x.Id);

        builder.Property(x => x.Status)
            .HasConversion<int>();

        builder.Property(x => x.LastMessageSequence)
            .IsConcurrencyToken();

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.UserAId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.UserBId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasIndex(x => new
        {
            x.UserAId,
            x.UserBId
        })
        .IsUnique()
        .HasFilter(
            "\"UserAId\" IS NOT NULL AND \"UserBId\" IS NOT NULL");

        builder.HasIndex(x => new
        {
            x.UserAId,
            x.UpdatedAtUtc
        });

        builder.HasIndex(x => new
        {
            x.UserBId,
            x.UpdatedAtUtc
        });
    }
}