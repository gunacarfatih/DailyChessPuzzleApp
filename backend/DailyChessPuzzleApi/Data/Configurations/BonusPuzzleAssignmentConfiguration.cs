using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations
{
    public sealed class BonusPuzzleAssignmentConfiguration
        : IEntityTypeConfiguration<BonusPuzzleAssignment>
    {
        public void Configure(EntityTypeBuilder<BonusPuzzleAssignment> entity)
        {

                        entity.Property(x => x.HintCount)
                            .HasDefaultValue(0)
                            .IsRequired();

                        entity.Property(x => x.IsScoreDepleted)
                            .HasDefaultValue(false)
                            .IsRequired();

                        entity.Property(x => x.LastHintMoveIndex)
                            .IsRequired(false);


                        entity.HasKey(x => x.Id);

                        entity.Property(x => x.CountryCode)
                            .HasMaxLength(2)
                            .IsRequired(false);

                        // Kullanıcı başına günde yalnızca bir bonus.
                        entity.HasIndex(x => new
                        {
                            x.UserId,
                            x.PuzzleDate
                        })
                        .IsUnique();

                        entity.Property(x => x.CurrentMoveIndex)
                            .HasDefaultValue(1)
                            .IsRequired();

                        entity.Property(x => x.WrongMoves)
                            .HasDefaultValue(0)
                            .IsRequired();

                        entity.Property(x => x.UsedHint)
                            .HasDefaultValue(false)
                            .IsRequired();

                        // Bonus açılana kadar başlangıç zamanı null olabilir.
                        entity.Property(x => x.StartedAtUtc)
                            .IsRequired(false);

                        entity.Property(x => x.IsCompleted)
                            .HasDefaultValue(false)
                            .IsRequired();

                        entity.Property(x => x.CreatedAtUtc)
                            .IsRequired();

                        entity.HasOne(x => x.User)
                            .WithMany()
                            .HasForeignKey(x => x.UserId)
                            .OnDelete(DeleteBehavior.Restrict);

                        entity.HasOne(x => x.Puzzle)
                            .WithMany()
                            .HasForeignKey(x => x.PuzzleId)
                            .OnDelete(DeleteBehavior.Restrict);

                        entity.HasOne(x => x.PuzzleAttempt)
                            .WithMany()
                            .HasForeignKey(x => x.PuzzleAttemptId)
                            .IsRequired(false)
                            .OnDelete(DeleteBehavior.Restrict);
        }
    }
}
