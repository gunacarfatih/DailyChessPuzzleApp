using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class UserReportConfiguration
    : IEntityTypeConfiguration<UserReport>
{
    public void Configure(EntityTypeBuilder<UserReport> entity)
    {
        entity.ToTable("UserReports", table =>
        {
            table.HasCheckConstraint(
                "CK_UserReports_DifferentUsers",
                "\"ReporterId\" <> \"ReportedUserId\"");

            table.HasCheckConstraint(
                "CK_UserReports_Reason",
                "\"Reason\" BETWEEN 1 AND 6");

            table.HasCheckConstraint(
                "CK_UserReports_Status",
                "\"Status\" BETWEEN 1 AND 4");
        });

        entity.HasKey(x => x.Id);

        entity.Property(x => x.Id)
            .ValueGeneratedNever();

        entity.Property(x => x.Description)
            .HasMaxLength(1000);

        entity.HasIndex(x => new
        {
            x.ReporterId,
            x.ReportedUserId,
            x.CreatedAtUtc
        });

        entity.HasIndex(x => new
        {
            x.Status,
            x.CreatedAtUtc
        });

        entity.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.ReporterId)
            .OnDelete(DeleteBehavior.SetNull);

        entity.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.ReportedUserId)
            .OnDelete(DeleteBehavior.SetNull);
    }
}