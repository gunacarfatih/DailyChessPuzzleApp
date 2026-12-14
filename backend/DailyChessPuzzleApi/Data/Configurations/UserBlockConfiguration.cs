using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class UserBlockConfiguration
    : IEntityTypeConfiguration<UserBlock>
{
    public void Configure(EntityTypeBuilder<UserBlock> entity)
    {
        entity.ToTable("UserBlocks", table =>
        {
            table.HasCheckConstraint(
                "CK_UserBlocks_DifferentUsers",
                "\"BlockerId\" <> \"BlockedUserId\"");
        });

        entity.HasKey(x => new
        {
            x.BlockerId,
            x.BlockedUserId
        });

        entity.HasIndex(x => x.BlockedUserId);

        entity.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.BlockerId)
            .OnDelete(DeleteBehavior.Cascade);

        entity.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.BlockedUserId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}