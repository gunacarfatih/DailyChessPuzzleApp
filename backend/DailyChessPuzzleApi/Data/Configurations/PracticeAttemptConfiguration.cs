using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Practice;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class PracticeAttemptConfiguration
    : IEntityTypeConfiguration<PracticeAttempt>
{
    public void Configure(
        EntityTypeBuilder<PracticeAttempt> builder)
    {
        builder.ToTable("PracticeAttempts");

        builder.HasKey(x => x.Id);

        builder.Property(x => x.Id)
            .ValueGeneratedNever();

        builder.Property(x => x.Themes)
            .IsRequired();

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne<Puzzle>()
            .WithMany()
            .HasForeignKey(x => x.PuzzleId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasIndex(x => new
        {
            x.SessionId,
            x.PuzzleId
        }).IsUnique();

        builder.HasIndex(x => new
        {
            x.UserId,
            x.CompletedAtUtc
        });

        builder.HasIndex(x => new
        {
            x.UserId,
            x.Outcome
        });
    }
}