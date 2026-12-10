using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations
{
    public sealed class LeaderboardScoreConfiguration
        : IEntityTypeConfiguration<LeaderboardScore>
    {
        public void Configure(EntityTypeBuilder<LeaderboardScore> entity)
        {
                        entity.HasKey(x => x.Id);

                        entity.Property(x => x.ClientId)
                            .HasMaxLength(105)
                            .IsRequired();

                        entity.Property(x => x.Period)
                            .HasMaxLength(10)
                            .IsRequired();

                        entity.Property(x => x.PeriodKey)
                            .HasMaxLength(20)
                            .IsRequired();

                        entity.Property(x => x.CountryCode)
                            .HasMaxLength(2);

                        entity.Property(x => x.Revision)
                            .HasDefaultValue(0L)
                            .IsRequired();

                        // Global leaderboard benzersizliği.
                        entity.HasIndex(x => new
                        {
                            x.ClientId,
                            x.Period,
                            x.PeriodKey
                        })
                        .IsUnique()
                        .HasFilter("\"CountryCode\" IS NULL");

                        // Ülke leaderboard benzersizliği.
                        entity.HasIndex(x => new
                        {
                            x.ClientId,
                            x.Period,
                            x.PeriodKey,
                            x.CountryCode
                        })
                        .IsUnique()
                        .HasFilter("\"CountryCode\" IS NOT NULL");

                        entity.HasIndex(x => new
                        {
                            x.Period,
                            x.PeriodKey,
                            x.CountryCode,
                            x.TotalScore,
                            x.SolvedCount
                        });

                        entity.HasIndex(x => new
                        {
                            x.UserId,
                            x.Period,
                            x.PeriodKey,
                            x.CountryCode
                        });

                        entity.HasOne<User>()
                            .WithMany()
                            .HasForeignKey(x => x.UserId)
                            .OnDelete(DeleteBehavior.SetNull);

                        entity.Property(x => x.TotalScore)
                            .HasPrecision(18, 4);
        }
    }
}
