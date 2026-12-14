using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Rush;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class RushResultConfiguration
    : IEntityTypeConfiguration<RushResult>
{
    public void Configure(EntityTypeBuilder<RushResult> builder)
    {
        builder.ToTable("RushResults");

        builder.HasKey(x => x.SessionId);

        builder.Property(x => x.SessionId)
            .ValueGeneratedNever();

        builder.Property(x => x.CountryCode)
            .HasMaxLength(2);

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasIndex(x => new
        {
            x.DurationSeconds,
            x.PlayedOn,
            x.Score
        });

        builder.HasIndex(x => new
        {
            x.DurationSeconds,
            x.CountryCode,
            x.PlayedOn,
            x.Score
        });

        builder.HasIndex(x => new
        {
            x.UserId,
            x.DurationSeconds,
            x.PlayedOn
        });
    }
}