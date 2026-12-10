using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations
{
    public sealed class UserAchievementConfiguration
        : IEntityTypeConfiguration<UserAchievement>
    {
        public void Configure(EntityTypeBuilder<UserAchievement> entity)
        {
                entity.HasKey(x => x.Id);

                entity.Property(x => x.AchievementId)
                    .HasMaxLength(64)
                    .IsRequired();

                entity.Property(x => x.UnlockedAtUtc)
                    .HasColumnType("timestamp with time zone")
                    .IsRequired();

                entity.HasIndex(x => new
                {
                    x.UserId,
                    x.AchievementId
                })
                .IsUnique();

                entity.HasOne(x => x.User)
                    .WithMany()
                    .HasForeignKey(x => x.UserId)
                    .OnDelete(DeleteBehavior.Cascade);

                entity.ToTable("UserAchievements", table =>
                {
                    table.HasCheckConstraint(
                        "CK_UserAchievements_AchievementId",
                        "\"AchievementId\" ~ '^[a-z][a-z0-9_]*$'");
                });
        }
    }
}
