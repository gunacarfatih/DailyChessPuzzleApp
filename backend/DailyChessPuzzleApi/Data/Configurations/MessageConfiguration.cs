using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class MessageConfiguration
    : IEntityTypeConfiguration<Message>
{
    public void Configure(EntityTypeBuilder<Message> builder)
    {
        builder.ToTable("Messages", table =>
        {
            table.HasCheckConstraint(
                "CK_Messages_Sequence",
                "\"Sequence\" > 0");

            table.HasCheckConstraint(
                "CK_Messages_Version",
                "\"Version\" >= 0");

            table.HasCheckConstraint(
                "CK_Messages_Type",
                "\"Type\" BETWEEN 1 AND 3");

            table.HasCheckConstraint(
                "CK_Messages_Content",
                "(\"DeletedForEveryoneAtUtc\" IS NOT NULL " +
                "AND \"Content\" IS NULL AND \"SystemPayloadJson\" IS NULL) OR " +
                "(\"DeletedForEveryoneAtUtc\" IS NULL AND (" +
                "(\"Type\" = 1 AND \"Content\" IS NOT NULL " +
                "AND char_length(btrim(\"Content\")) > 0 " +
                "AND \"SystemPayloadJson\" IS NULL) OR " +
                "(\"Type\" IN (2, 3) AND \"Content\" IS NULL " +
                "AND \"SystemPayloadJson\" IS NOT NULL)))");

            table.HasCheckConstraint(
                "CK_Messages_EditTime",
                "\"EditedAtUtc\" IS NULL OR " +
                "\"EditedAtUtc\" >= \"CreatedAtUtc\"");

            table.HasCheckConstraint(
                "CK_Messages_DeleteTime",
                "\"DeletedForEveryoneAtUtc\" IS NULL OR " +
                "\"DeletedForEveryoneAtUtc\" >= \"CreatedAtUtc\"");
        });

        builder.HasKey(x => x.Id);

        builder.Property(x => x.Type)
            .HasConversion<int>();

        builder.Property(x => x.OriginalContentFingerprint)
            .HasMaxLength(64)
            .IsRequired();

        builder.Property(x => x.Content)
            .HasMaxLength(1000);

        builder.Property(x => x.SystemPayloadJson)
            .HasColumnType("jsonb");

        builder.Property(x => x.Version)
            .IsConcurrencyToken();

        builder.HasOne<Conversation>()
            .WithMany()
            .HasForeignKey(x => x.ConversationId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.SenderId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasIndex(x => new
        {
            x.ConversationId,
            x.Sequence
        })
        .IsUnique();

        builder.HasIndex(x => new
        {
            x.ConversationId,
            x.SenderId,
            x.ClientMessageId
        })
        .IsUnique()
        .HasFilter("\"SenderId\" IS NOT NULL");

        builder.HasIndex(x => new
        {
            x.SenderId,
            x.CreatedAtUtc
        });
    }
}