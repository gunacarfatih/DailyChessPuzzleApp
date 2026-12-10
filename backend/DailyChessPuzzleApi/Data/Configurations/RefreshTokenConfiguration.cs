using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations
{
    public sealed class RefreshTokenConfiguration
        : IEntityTypeConfiguration<RefreshToken>
    {
        public void Configure(EntityTypeBuilder<RefreshToken> entity)
        {
                        entity.HasKey(x => x.Id);
                        entity.Property(x => x.TokenHash)
                            .HasMaxLength(64)
                            .IsRequired();
                        entity.Property(x => x.FamilyId)
                            .HasDefaultValueSql("gen_random_uuid()")
                            .IsRequired();
                        entity.Property(x => x.ReplacedByTokenHash)
                            .HasMaxLength(64);
                        entity.HasIndex(x => x.FamilyId);
                        entity.HasIndex(x => x.TokenHash).IsUnique();
                        entity.HasIndex(x => new { x.UserId, x.ExpiresAtUtc });
                        entity.HasOne<User>()
                            .WithMany()
                            .HasForeignKey(x => x.UserId)
                            .OnDelete(DeleteBehavior.Cascade);
        }
    }
}
