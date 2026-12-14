using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations;

public sealed class SocialPrivacySettingsConfiguration
    : IEntityTypeConfiguration<SocialPrivacySettings>
{
    public void Configure(
        EntityTypeBuilder<SocialPrivacySettings> entity)
    {
        entity.ToTable("SocialPrivacySettings", table =>
        {
            table.HasCheckConstraint(
                "CK_SocialPrivacy_FriendRequests",
                "\"FriendRequests\" IN (1, 3)");

            table.HasCheckConstraint(
                "CK_SocialPrivacy_Messages",
                "\"Messages\" IN (1, 2, 3)");

            table.HasCheckConstraint(
                "CK_SocialPrivacy_BattleInvites",
                "\"BattleInvites\" IN (2, 3)");

            table.HasCheckConstraint(
                "CK_SocialPrivacy_OnlineStatus",
                "\"OnlineStatus\" IN (1, 2, 3)");

            table.HasCheckConstraint(
                "CK_SocialPrivacy_LastSeen",
                "\"LastSeen\" IN (1, 2, 3)");
        });

        entity.HasKey(x => x.UserId);

        entity.Property(x => x.UserId)
            .ValueGeneratedNever();

        entity.HasOne<User>()
            .WithOne()
            .HasForeignKey<SocialPrivacySettings>(
                x => x.UserId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}