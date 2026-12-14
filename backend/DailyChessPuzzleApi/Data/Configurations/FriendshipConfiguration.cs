using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class FriendshipConfiguration
    : IEntityTypeConfiguration<Friendship>
{
    public void Configure(EntityTypeBuilder<Friendship> entity)
    {
        entity.ToTable("Friendships", table =>
        {
            table.HasCheckConstraint(
                "CK_Friendships_OrderedUsers",
                "\"UserAId\" < \"UserBId\"");
        });

        entity.HasKey(x => new
        {
            x.UserAId,
            x.UserBId
        });

        entity.HasIndex(x => x.UserBId);

        entity.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.UserAId)
            .OnDelete(DeleteBehavior.Cascade);

        entity.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.UserBId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}