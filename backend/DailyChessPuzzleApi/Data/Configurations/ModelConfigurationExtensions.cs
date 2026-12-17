using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Data.Configurations;

internal static class ModelConfigurationExtensions
{
    internal static void ApplyApplicationConfigurations(
        this ModelBuilder modelBuilder)
    {
        modelBuilder.ApplyConfiguration(new BattleMatchConfiguration());
        modelBuilder.ApplyConfiguration(new BattlePlayerResultConfiguration());
        modelBuilder.ApplyConfiguration(new BattlePlayerProfileConfiguration());
        modelBuilder.ApplyConfiguration(new BattleInvitationConfiguration());
        modelBuilder.ApplyConfiguration(new ConversationConfiguration());
        modelBuilder.ApplyConfiguration(new ConversationMemberConfiguration());
        modelBuilder.ApplyConfiguration(new MessageRequestConfiguration());
        modelBuilder.ApplyConfiguration(new MessageConfiguration());
        modelBuilder.ApplyConfiguration(new MessageDeletionConfiguration());
        modelBuilder.ApplyConfiguration(new MessageReportConfiguration());
        modelBuilder.ApplyConfiguration(new FriendshipConfiguration());
        modelBuilder.ApplyConfiguration(new FriendRequestConfiguration());
        modelBuilder.ApplyConfiguration(new UserBlockConfiguration());
        modelBuilder.ApplyConfiguration(new SocialPrivacySettingsConfiguration());
        modelBuilder.ApplyConfiguration(new UserReportConfiguration());
        modelBuilder.ApplyConfiguration(new ProfileProgressConfiguration());
        modelBuilder.ApplyConfiguration(new UserAchievementConfiguration());
        modelBuilder.ApplyConfiguration(new UserStreakConfiguration());
        modelBuilder.ApplyConfiguration(new UserConfiguration());
        modelBuilder.ApplyConfiguration(new RefreshTokenConfiguration());
        modelBuilder.ApplyConfiguration(new PuzzleConfiguration());
        modelBuilder.ApplyConfiguration(new DailyPuzzleConfiguration());
        modelBuilder.ApplyConfiguration(new BonusPuzzleAssignmentConfiguration());
        modelBuilder.ApplyConfiguration(new PuzzleGameSessionConfiguration());
        modelBuilder.ApplyConfiguration(new PuzzleAttemptConfiguration());
        modelBuilder.ApplyConfiguration(new LeaderboardCacheOutboxConfiguration());
        modelBuilder.ApplyConfiguration(new LeaderboardCacheOutboxDeliveryConfiguration());
        modelBuilder.ApplyConfiguration(new LeaderboardScoreConfiguration());
        modelBuilder.ApplyConfiguration(new RushResultConfiguration());
        modelBuilder.ApplyConfiguration(new PracticeAttemptConfiguration());
        modelBuilder.ApplyConfiguration(new RushLeaderboardOutboxConfiguration());
    }
}
