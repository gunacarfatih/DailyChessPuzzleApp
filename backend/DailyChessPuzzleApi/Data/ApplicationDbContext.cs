using DailyChessPuzzleApi.Data.Configurations;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Models.Practice;
using DailyChessPuzzleApi.Models.Rush;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Data;

public class ApplicationDbContext : DbContext
{
    public ApplicationDbContext(DbContextOptions<ApplicationDbContext> options)
        : base(options)
    {
    }

    // Identity and authentication
    public DbSet<User> Users => Set<User>();
    public DbSet<PendingRegistration> PendingRegistrations => Set<PendingRegistration>();
    public DbSet<RegistrationEmailQuota> RegistrationEmailQuotas => Set<RegistrationEmailQuota>();
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();

    // Daily and bonus puzzles
    public DbSet<Puzzle> Puzzles => Set<Puzzle>();
    public DbSet<DailyPuzzle> DailyPuzzles => Set<DailyPuzzle>();
    public DbSet<PuzzleAttempt> PuzzleAttempts => Set<PuzzleAttempt>();
    public DbSet<BonusPuzzleAssignment> BonusPuzzleAssignments => Set<BonusPuzzleAssignment>();
    public DbSet<PuzzleGameSession> PuzzleGameSessions => Set<PuzzleGameSession>();

    // Leaderboards
    public DbSet<LeaderboardScore> LeaderboardScores => Set<LeaderboardScore>();
    public DbSet<LeaderboardCacheOutbox> LeaderboardCacheOutboxes => Set<LeaderboardCacheOutbox>();
    public DbSet<LeaderboardCacheOutboxDelivery> LeaderboardCacheOutboxDeliveries => Set<LeaderboardCacheOutboxDelivery>();

    // Profile progression
    public DbSet<ProfileProgress> ProfileProgress => Set<ProfileProgress>();
    public DbSet<UserAchievement> UserAchievements => Set<UserAchievement>();
    public DbSet<UserStreak> UserStreaks => Set<UserStreak>();

    // Puzzle Rush
    public DbSet<RushResult> RushResults => Set<RushResult>();
    public DbSet<RushLeaderboardOutbox> RushLeaderboardOutboxes => Set<RushLeaderboardOutbox>();

    // Puzzle Practice
    public DbSet<PracticeAttempt> PracticeAttempts => Set<PracticeAttempt>();

    // Friendship and social
    public DbSet<Friendship> Friendships => Set<Friendship>();
    public DbSet<FriendRequest> FriendRequests => Set<FriendRequest>();
    public DbSet<UserBlock> UserBlocks => Set<UserBlock>();
    public DbSet<SocialPrivacySettings> SocialPrivacySettings => Set<SocialPrivacySettings>();
    public DbSet<UserReport> UserReports => Set<UserReport>();

    // Messaging
    public DbSet<Conversation> Conversations => Set<Conversation>();
    public DbSet<ConversationMember> ConversationMembers => Set<ConversationMember>();
    public DbSet<MessageRequest> MessageRequests => Set<MessageRequest>();
    public DbSet<Message> Messages => Set<Message>();
    public DbSet<MessageDeletion> MessageDeletions => Set<MessageDeletion>();
    public DbSet<MessageReport> MessageReports => Set<MessageReport>();

    // Puzzle Battle
    public DbSet<BattleMatch> BattleMatches => Set<BattleMatch>();
    public DbSet<BattlePlayerResult> BattlePlayerResults => Set<BattlePlayerResult>();
    public DbSet<BattlePlayerProfile> BattlePlayerProfiles => Set<BattlePlayerProfile>();
    public DbSet<BattleInvitation> BattleInvitations => Set<BattleInvitation>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        modelBuilder.ApplyApplicationConfigurations();
    }
}
