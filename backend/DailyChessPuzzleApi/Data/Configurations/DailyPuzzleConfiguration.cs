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

            // Her tarih ve kullanıcı grubu için tek atama.
            entity.HasIndex(x => new
            {
                x.PuzzleDate,
                x.Audience
            })
            .IsUnique();

            // Bir bulmaca yalnızca bir kez günlük bulmaca olabilir.
            entity.HasIndex(x => x.PuzzleId)
                .IsUnique();

            entity.HasOne(x => x.Puzzle)
                .WithMany(x => x.DailyPuzzles)
                .HasForeignKey(x => x.PuzzleId)
                .OnDelete(DeleteBehavior.Restrict);
        }
    }
}
