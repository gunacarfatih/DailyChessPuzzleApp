using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations
{
    public sealed class LeaderboardCacheOutboxDeliveryConfiguration
        : IEntityTypeConfiguration<LeaderboardCacheOutboxDelivery>
    {
        public void Configure(EntityTypeBuilder<LeaderboardCacheOutboxDelivery> entity)
        {
                        entity.HasKey(x => x.Id);

                        entity.Property(x => x.TargetClientId)
                            .HasMaxLength(105)
                            .IsRequired();

                        entity.Property(x => x.IsRemoval)
                            .HasDefaultValue(false)
                            .IsRequired();

                        entity.Property(x => x.Period)
                            .HasMaxLength(10)
                            .IsRequired();

                        entity.Property(x => x.PeriodKey)
                            .HasMaxLength(20)
                            .IsRequired();

                        entity.Property(x => x.CountryCode)
                            .HasMaxLength(2);

                        entity.Property(x => x.CacheKey)
                            .HasMaxLength(300)
                            .IsRequired();

                        entity.Property(x => x.LastError)
                            .HasMaxLength(2000);

                        entity.Property(x => x.LockedBy)
                            .HasMaxLength(100);

                        entity.HasOne(x => x.Outbox)
                            .WithMany(x => x.Deliveries)
                            .HasForeignKey(x => x.OutboxId)
                            .OnDelete(DeleteBehavior.Cascade);

                        entity.HasIndex(x => new
                        {
                            x.Status,
                            x.NextRetryAtUtc,
                            x.CreatedAtUtc
                        });

                        entity.HasIndex(x => x.TargetUserId);

                        entity.HasOne<User>()
                            .WithMany()
                            .HasForeignKey(x => x.TargetUserId)
                            .OnDelete(DeleteBehavior.SetNull);

                        entity.HasIndex(x => new
                        {
                            x.OutboxId,
                            x.TargetClientId,
                            x.IsRemoval,
                            x.Period,
                            x.PeriodKey
                        })
                        .IsUnique()
                        .HasFilter("\"CountryCode\" IS NULL");

                        entity.HasIndex(x => new
                        {
                            x.OutboxId,
                            x.TargetClientId,
                            x.IsRemoval,
                            x.Period,
                            x.PeriodKey,
                            x.CountryCode
                        })
                        .IsUnique()
                        .HasFilter("\"CountryCode\" IS NOT NULL");

                        entity.Property(x => x.TotalScore)
                            .HasPrecision(18, 4);
        }
    }
}
