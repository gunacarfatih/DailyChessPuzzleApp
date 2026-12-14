using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Messaging;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class MessageReportConfiguration
    : IEntityTypeConfiguration<MessageReport>
{
    public void Configure(
        EntityTypeBuilder<MessageReport> builder)
    {
        builder.ToTable("MessageReports", table =>
        {
            table.HasCheckConstraint(
                "CK_MessageReports_DifferentUsers",
                "\"ReporterId\" <> \"ReportedUserId\"");

            table.HasCheckConstraint(
                "CK_MessageReports_Reason",
                "\"Reason\" BETWEEN 1 AND 5");

            table.HasCheckConstraint(
                "CK_MessageReports_Status",
                "\"Status\" BETWEEN 1 AND 4");
        });

        builder.HasKey(x => x.Id);

        builder.Property(x => x.Reason)
            .HasConversion<int>();

        builder.Property(x => x.Status)
            .HasConversion<int>();

        builder.Property(x => x.Description)
            .HasMaxLength(1000);

        builder.HasOne<Message>()
            .WithMany()
            .HasForeignKey(x => x.MessageId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.ReporterId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.ReportedUserId)
            .OnDelete(DeleteBehavior.SetNull);

        builder.HasIndex(x => new
        {
            x.MessageId,
            x.ReporterId
        })
        .IsUnique()
        .HasFilter("\"ReporterId\" IS NOT NULL");

        builder.HasIndex(x => new
        {
            x.Status,
            x.CreatedAtUtc
        });
    }
}