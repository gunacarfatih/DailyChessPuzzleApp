using DailyChessPuzzleApi.Models.Rush;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class RushLeaderboardOutboxConfiguration
    : IEntityTypeConfiguration<RushLeaderboardOutbox>
{
    public void Configure(
        EntityTypeBuilder<RushLeaderboardOutbox> builder)
    {
        builder.ToTable("RushLeaderboardOutboxes");

        builder.HasKey(x => x.Id);

        builder.Property(x => x.CountryCode)
            .HasMaxLength(2);

        builder.HasIndex(x => new
        {
            x.ProcessedAtUtc,
            x.NextAttemptAtUtc,
            x.Id
        });

        builder.HasIndex(x => x.CreatedAtUtc);
    }
}