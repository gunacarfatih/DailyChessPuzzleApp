using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations
{
    public sealed class LeaderboardCacheOutboxConfiguration
        : IEntityTypeConfiguration<LeaderboardCacheOutbox>
    {
        public void Configure(EntityTypeBuilder<LeaderboardCacheOutbox> entity)
        {
                        entity.HasKey(x => x.Id);

                        entity.Property(x => x.ClientId)
                            .HasMaxLength(105)
                            .IsRequired();

                        entity.HasIndex(x => x.PuzzleAttemptId);

                        entity.HasIndex(x => x.UserId);

                        entity.HasIndex(x => x.CreatedAtUtc);

                        entity.HasOne<PuzzleAttempt>()
                            .WithMany()
                            .HasForeignKey(x => x.PuzzleAttemptId)
                            .IsRequired(false)
                            .OnDelete(DeleteBehavior.Restrict);

                        entity.HasOne<User>()
                            .WithMany()
                            .HasForeignKey(x => x.UserId)
                            .OnDelete(DeleteBehavior.SetNull);
        }
    }
}
