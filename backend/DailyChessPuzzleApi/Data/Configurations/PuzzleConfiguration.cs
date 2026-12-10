using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations
{
    public sealed class PuzzleConfiguration
        : IEntityTypeConfiguration<Puzzle>
    {
        public void Configure(EntityTypeBuilder<Puzzle> entity)
        {
                        entity.HasKey(x => x.Id);

                        entity.HasIndex(x => x.LichessPuzzleId)
                            .IsUnique();

                        // Bonus havuzundaki aktif ve yüksek rating'li
                        // bulmacaların filtrelenmesini hızlandırır.
                        entity.HasIndex(x => new
                        {
                            x.IsActive,
                            x.Rating
                        });
        }
    }
}
