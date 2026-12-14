using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class FriendRequestConfiguration
    : IEntityTypeConfiguration<FriendRequest>
{
    public void Configure(EntityTypeBuilder<FriendRequest> entity)
    {
        entity.ToTable("FriendRequests", table =>
        {
            table.HasCheckConstraint(
                "CK_FriendRequests_DifferentUsers",
                "\"SenderId\" <> \"RecipientId\"");

            table.HasCheckConstraint(
                "CK_FriendRequests_OrderedUsers",
                "\"UserAId\" < \"UserBId\"");

            table.HasCheckConstraint(
                "CK_FriendRequests_ValidPair",
                """
                (
                    ("SenderId" = "UserAId"
                     AND "RecipientId" = "UserBId")
                    OR
                    ("SenderId" = "UserBId"
                     AND "RecipientId" = "UserAId")
                )
                """);

            table.HasCheckConstraint(
                "CK_FriendRequests_Status",
                "\"Status\" BETWEEN 1 AND 5");

            table.HasCheckConstraint(
                "CK_FriendRequests_Expiration",
                "\"ExpiresAtUtc\" > \"CreatedAtUtc\"");

            table.HasCheckConstraint(
                "CK_FriendRequests_Response",
                """
                ("Status" = 1 AND "RespondedAtUtc" IS NULL)
                OR
                ("Status" <> 1 AND "RespondedAtUtc" IS NOT NULL)
                """);
        });

        entity.HasKey(x => x.Id);

        entity.Property(x => x.Id)
            .ValueGeneratedNever();

        entity.HasIndex(x => new
        {
            x.UserAId,
            x.UserBId
        })
        .IsUnique()
        .HasFilter("\"Status\" = 1");

        entity.HasIndex(x => new
        {
            x.SenderId,
            x.Status,
            x.CreatedAtUtc
        });

        entity.HasIndex(x => new
        {
            x.RecipientId,
            x.Status,
            x.CreatedAtUtc
        });

        entity.HasIndex(x => new
        {
            x.Status,
            x.ExpiresAtUtc
        });

        entity.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.SenderId)
            .OnDelete(DeleteBehavior.Cascade);

        entity.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.RecipientId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}