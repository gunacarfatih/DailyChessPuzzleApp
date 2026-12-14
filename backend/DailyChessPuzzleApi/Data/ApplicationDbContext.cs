using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Models.Social;
        using DailyChessPuzzleApi.Data.Configurations;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Rush;
using DailyChessPuzzleApi.Models.Practice;
        using Microsoft.EntityFrameworkCore;

        namespace DailyChessPuzzleApi.Data
        {
            public class ApplicationDbContext : DbContext
            {
                public ApplicationDbContext(DbContextOptions<ApplicationDbContext> options)
                    : base(options)
                {
                }

                public DbSet<User> Users => Set<User>();

    public DbSet<BattleMatch> BattleMatches =>
        Set<BattleMatch>();

    public DbSet<BattlePlayerResult> BattlePlayerResults =>
        Set<BattlePlayerResult>();

    public DbSet<BattlePlayerProfile> BattlePlayerProfiles =>
        Set<BattlePlayerProfile>();

    public DbSet<BattleInvitation> BattleInvitations =>
        Set<BattleInvitation>();


    public DbSet<Conversation> Conversations
        => Set<Conversation>();

    public DbSet<ConversationMember> ConversationMembers
        => Set<ConversationMember>();

    public DbSet<MessageRequest> MessageRequests
        => Set<MessageRequest>();

    public DbSet<Message> Messages
        => Set<Message>();

    public DbSet<MessageDeletion> MessageDeletions
        => Set<MessageDeletion>();

    public DbSet<MessageReport> MessageReports
        => Set<MessageReport>();
        public DbSet<Friendship> Friendships => Set<Friendship>();

        public DbSet<FriendRequest> FriendRequests => Set<FriendRequest>();

        public DbSet<UserBlock> UserBlocks => Set<UserBlock>();

        public DbSet<SocialPrivacySettings> SocialPrivacySettings
            => Set<SocialPrivacySettings>();

        public DbSet<UserReport> UserReports => Set<UserReport>();


                public DbSet<PendingRegistration> PendingRegistrations
                    => Set<PendingRegistration>();
                public DbSet<RegistrationEmailQuota> RegistrationEmailQuotas => Set<RegistrationEmailQuota>();
                public DbSet<Puzzle> Puzzles => Set<Puzzle>();
                public DbSet<RushResult> RushResults => Set<RushResult>();

    public DbSet<PracticeAttempt> PracticeAttempts => Set<PracticeAttempt>();

    public DbSet<RushLeaderboardOutbox> RushLeaderboardOutboxes
        => Set<RushLeaderboardOutbox>();
                public DbSet<DailyPuzzle> DailyPuzzles => Set<DailyPuzzle>();
                public DbSet<PuzzleAttempt> PuzzleAttempts => Set<PuzzleAttempt>();

                public DbSet<BonusPuzzleAssignment> BonusPuzzleAssignments
                    => Set<BonusPuzzleAssignment>();

                public DbSet<PuzzleGameSession> PuzzleGameSessions
                    => Set<PuzzleGameSession>();

                public DbSet<LeaderboardCacheOutbox> LeaderboardCacheOutboxes
                    => Set<LeaderboardCacheOutbox>();

                public DbSet<LeaderboardCacheOutboxDelivery> LeaderboardCacheOutboxDeliveries
                    => Set<LeaderboardCacheOutboxDelivery>();

                public DbSet<LeaderboardScore> LeaderboardScores
                    => Set<LeaderboardScore>();

                public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();
                public DbSet<ProfileProgress> ProfileProgress => Set<ProfileProgress>();
                public DbSet<UserAchievement> UserAchievements => Set<UserAchievement>();
                public DbSet<UserStreak> UserStreaks => Set<UserStreak>();

        protected override void OnModelCreating(ModelBuilder modelBuilder)
        {
            base.OnModelCreating(modelBuilder);

        modelBuilder.ApplyConfiguration(
            new BattleMatchConfiguration());

        modelBuilder.ApplyConfiguration(
            new BattlePlayerResultConfiguration());

        modelBuilder.ApplyConfiguration(
            new BattlePlayerProfileConfiguration());

        modelBuilder.ApplyConfiguration(
            new BattleInvitationConfiguration());


        modelBuilder.ApplyConfiguration(
            new ConversationConfiguration());

        modelBuilder.ApplyConfiguration(
            new ConversationMemberConfiguration());

        modelBuilder.ApplyConfiguration(
            new MessageRequestConfiguration());

        modelBuilder.ApplyConfiguration(
            new MessageConfiguration());

        modelBuilder.ApplyConfiguration(
            new MessageDeletionConfiguration());

        modelBuilder.ApplyConfiguration(
            new MessageReportConfiguration());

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
        modelBuilder.ApplyConfiguration(
            new RushLeaderboardOutboxConfiguration());
        }
    }
}
