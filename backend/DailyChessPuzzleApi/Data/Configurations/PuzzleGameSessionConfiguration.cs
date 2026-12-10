using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations
{
    public sealed class PuzzleGameSessionConfiguration
        : IEntityTypeConfiguration<PuzzleGameSession>
    {
        public void Configure(EntityTypeBuilder<PuzzleGameSession> entity)
        {

                        entity.Property(x => x.HintCount)
                            .HasDefaultValue(0)
                            .IsRequired();

                        entity.Property(x => x.IsScoreDepleted)
                            .HasDefaultValue(false)
                            .IsRequired();

                        entity.Property(x => x.LastHintMoveIndex)
                            .IsRequired(false);


                        entity.Property(x => x.CompletedScore).HasPrecision(18, 4);
                        entity.HasKey(x => x.Id);

                        entity.Property(x => x.CountryCode)
                            .HasMaxLength(2)
                            .IsRequired(false);

                        entity.Property(x => x.ClientId)
                            .HasMaxLength(100);

                        entity.Property(x => x.CurrentMoveIndex)
                            .HasDefaultValue(1)
                            .IsRequired();

                        entity.Property(x => x.WrongMoves)
                            .HasDefaultValue(0)
                            .IsRequired();

                        entity.Property(x => x.UsedHint)
                            .HasDefaultValue(false)
                            .IsRequired();

                        entity.Property(x => x.IsCompleted)
                            .HasDefaultValue(false)
                            .IsRequired();

                        entity.Property(x => x.StartedAtUtc)
                            .IsRequired();

                        entity.Property(x => x.CreatedAtUtc)
                            .IsRequired();

                        entity.HasOne(x => x.Puzzle)
                            .WithMany()
                            .HasForeignKey(x => x.PuzzleId)
                            .OnDelete(DeleteBehavior.Restrict);

                        entity.HasOne(x => x.User)
                            .WithMany()
                            .HasForeignKey(x => x.UserId)
                            .OnDelete(DeleteBehavior.Restrict);

                        // Kullanıcı ve gün başına tek aktif oturum.
                        entity.HasIndex(x => new
                        {
                            x.UserId,
                            x.PuzzleDate
                        })
                        .IsUnique()
                        .HasFilter("\"UserId\" IS NOT NULL AND \"IsCompleted\" = FALSE");

                        // Misafir kimliği ve gün başına tek aktif oturum.
                        entity.HasIndex(x => new
                        {
                            x.ClientId,
                            x.PuzzleDate
                        })
                        .IsUnique()
                        .HasFilter("\"UserId\" IS NULL AND \"ClientId\" IS NOT NULL AND \"IsCompleted\" = FALSE");
        }
    }
}
