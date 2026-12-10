using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations
{
    public sealed class ProfileProgressConfiguration
        : IEntityTypeConfiguration<ProfileProgress>
    {
        public void Configure(EntityTypeBuilder<ProfileProgress> entity)
        {
                        entity.HasKey(x => x.Id);

                        entity.Property(x => x.Kind)
                            .HasMaxLength(16)
                            .IsRequired();

                        entity.HasIndex(x => new
                        {
                            x.UserId,
                            x.PuzzleAttemptId
                        })
                        .IsUnique();

                        entity.HasIndex(x => new
                        {
                            x.UserId,
                            x.PlayedOn,
                            x.Kind
                        })
                        .IsUnique();

                        entity.HasOne(x => x.User)
                            .WithMany()
                            .HasForeignKey(x => x.UserId)
                            .OnDelete(DeleteBehavior.Cascade);

                        entity.HasOne(x => x.PuzzleAttempt)
                            .WithMany()
                            .HasForeignKey(x => x.PuzzleAttemptId)
                            .OnDelete(DeleteBehavior.Cascade);

                        entity.ToTable("ProfileProgress", table =>
                        {
                            table.HasCheckConstraint(
                                "CK_ProfileProgress_Kind",
                                "\"Kind\" IN ('daily', 'bonus')");

                            table.HasCheckConstraint(
                                "CK_ProfileProgress_Xp",
                                "\"Xp\" > 0");

                            table.HasCheckConstraint(
                                "CK_ProfileProgress_DifficultyBonus",
                                "\"DifficultyBonus\" IN (0, 25, 50)");

                            table.HasCheckConstraint(
                                "CK_ProfileProgress_WrongMoves",
                                "\"WrongMoves\" >= 0");
                        });
        }
    }
}
