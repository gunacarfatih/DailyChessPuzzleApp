using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class MessageDeletionConfiguration
    : IEntityTypeConfiguration<MessageDeletion>
{
    public void Configure(
        EntityTypeBuilder<MessageDeletion> builder)
    {
        builder.ToTable("MessageDeletions");

        builder.HasKey(x => new
        {
            x.MessageId,
            x.UserId
        });

        builder.HasOne<Message>()
            .WithMany()
            .HasForeignKey(x => x.MessageId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasIndex(x => new
        {
            x.UserId,
            x.DeletedAtUtc
        });
    }
}