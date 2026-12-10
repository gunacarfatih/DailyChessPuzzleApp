using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations
{
    public sealed class DailyPuzzleConfiguration
        : IEntityTypeConfiguration<DailyPuzzle>
    {
        public void Configure(EntityTypeBuilder<DailyPuzzle> entity)
        {
                        entity.HasKey(x => x.Id);

                        // Aynı gün Guest ve Registered için
                        // ayrı ayrı birer bulmaca atanabilir.
                        entity.HasIndex(x => new
                        {
                            x.PuzzleDate,
                            x.Audience
                        })
                        .IsUnique();

                        entity.HasOne(x => x.Puzzle)
                            .WithMany(x => x.DailyPuzzles)
                            .HasForeignKey(x => x.PuzzleId)
                            .OnDelete(DeleteBehavior.Restrict);
        }
    }
}
