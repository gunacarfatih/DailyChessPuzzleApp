using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class ConversationMemberConfiguration
    : IEntityTypeConfiguration<ConversationMember>
{
    public void Configure(
        EntityTypeBuilder<ConversationMember> builder)
    {
        builder.ToTable("ConversationMembers", table =>
        {
            table.HasCheckConstraint(
                "CK_ConversationMembers_Sequences",
                "\"LastDeliveredSequence\" >= 0 AND " +
                "\"LastReadSequence\" >= 0 AND " +
                "\"HiddenThroughSequence\" >= 0");

            table.HasCheckConstraint(
                "CK_ConversationMembers_ReadDelivered",
                "\"LastReadSequence\" <= \"LastDeliveredSequence\"");
        });

        builder.HasKey(x => new
        {
            x.ConversationId,
            x.UserId
        });

        builder.HasOne<Conversation>()
            .WithMany()
            .HasForeignKey(x => x.ConversationId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasIndex(x => new
        {
            x.UserId,
            x.UpdatedAtUtc
        });
    }
}