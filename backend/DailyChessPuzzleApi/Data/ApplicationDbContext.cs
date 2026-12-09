        using DailyChessPuzzleApi.Models;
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

                public DbSet<PendingRegistration> PendingRegistrations
                    => Set<PendingRegistration>();
                public DbSet<RegistrationEmailQuota> RegistrationEmailQuotas => Set<RegistrationEmailQuota>();
                public DbSet<Puzzle> Puzzles => Set<Puzzle>();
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

        modelBuilder.Entity<User>()
            .Property(x => x.PendingEmail)
            .HasMaxLength(254);

        modelBuilder.Entity<User>()
            .Property(x => x.EmailChangeCodeHash)
            .HasMaxLength(64);


                    modelBuilder.Entity<ProfileProgress>(entity =>
                    {
                        entity.HasKey(x => x.Id);

                        entity.Property(x => x.Kind)
                            .HasMaxLength(16)
                            .IsRequired();

                        entity.HasIndex(x => new
                        {
                            x.UserId,
                            x.PuzzleAttemptId
                        })
                        .IsUnique();

                        entity.HasIndex(x => new
                        {
                            x.UserId,
                            x.PlayedOn,
                            x.Kind
                        })
                        .IsUnique();

                        entity.HasOne(x => x.User)
                            .WithMany()
                            .HasForeignKey(x => x.UserId)
                            .OnDelete(DeleteBehavior.Cascade);

                        entity.HasOne(x => x.PuzzleAttempt)
                            .WithMany()
                            .HasForeignKey(x => x.PuzzleAttemptId)
                            .OnDelete(DeleteBehavior.Cascade);

                        entity.ToTable("ProfileProgress", table =>
                        {
                            table.HasCheckConstraint(
                                "CK_ProfileProgress_Kind",
                                "\"Kind\" IN ('daily', 'bonus')");

                            table.HasCheckConstraint(
                                "CK_ProfileProgress_Xp",
                                "\"Xp\" > 0");

                            table.HasCheckConstraint(
                                "CK_ProfileProgress_DifficultyBonus",
                                "\"DifficultyBonus\" IN (0, 25, 50)");

                            table.HasCheckConstraint(
                                "CK_ProfileProgress_WrongMoves",
                                "\"WrongMoves\" >= 0");
                        });
                    });

            modelBuilder.Entity<UserAchievement>(entity =>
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
            });

            modelBuilder.Entity<UserStreak>(entity =>
                    {
                        entity.HasKey(x => x.UserId);

                        entity.Property(x => x.UserId)
                            .ValueGeneratedNever();

                        entity.Property(x => x.CurrentStreak)
                            .IsRequired()
                            .HasDefaultValue(0);

                        entity.Property(x => x.BestStreak)
                            .IsRequired()
                            .HasDefaultValue(0);

                        entity.Property(x => x.LastSolvedOn)
                            .HasColumnType("date");

                        entity.Property(x => x.SevenDayRewardedAtUtc)
                            .HasColumnType("timestamp with time zone");

                        entity.Property(x => x.ThirtyDayRewardedAtUtc)
                            .HasColumnType("timestamp with time zone");

                        entity.Property(x => x.UpdatedAtUtc)
                            .HasColumnType("timestamp with time zone")
                            .IsRequired();

                        entity.HasOne(x => x.User)
                            .WithOne()
                            .HasForeignKey<UserStreak>(x => x.UserId)
                            .OnDelete(DeleteBehavior.Cascade);

                        entity.ToTable("UserStreaks", table =>
                        {
                            table.HasCheckConstraint(
                                "CK_UserStreaks_CurrentStreak",
                                "\"CurrentStreak\" >= 0");

                            table.HasCheckConstraint(
                                "CK_UserStreaks_BestStreak",
                                "\"BestStreak\" >= \"CurrentStreak\"");

                            table.HasCheckConstraint(
                                "CK_UserStreaks_LastSolvedOn",
                                """
                ("CurrentStreak" = 0 AND "LastSolvedOn" IS NULL)
                OR
                ("CurrentStreak" > 0 AND "LastSolvedOn" IS NOT NULL)
                """);

                            table.HasCheckConstraint(
                                "CK_UserStreaks_SevenDayReward",
                                """
                (
                    "BestStreak" < 7
                    AND "SevenDayRewardedAtUtc" IS NULL
                )
                OR
                (
                    "BestStreak" >= 7
                    AND "SevenDayRewardedAtUtc" IS NOT NULL
                )
                """);

                            table.HasCheckConstraint(
                                "CK_UserStreaks_ThirtyDayReward",
                                """
                (
                    "BestStreak" < 30
                    AND "ThirtyDayRewardedAtUtc" IS NULL
                )
                OR
                (
                    "BestStreak" >= 30
                    AND "ThirtyDayRewardedAtUtc" IS NOT NULL
                    AND "SevenDayRewardedAtUtc" IS NOT NULL
                    AND "ThirtyDayRewardedAtUtc" >= "SevenDayRewardedAtUtc"
                )
                """);
                        });
                    });

                    // USER
                    modelBuilder.Entity<User>(entity =>
                    {
                        entity.HasKey(x => x.Id);

                        entity.Property(x => x.Username)
                            .HasMaxLength(50)
                            .IsRequired();

                        entity.Property(x => x.FirstName)
                            .HasMaxLength(50)
                            .IsRequired();

                        entity.Property(x => x.LastName)
                            .HasMaxLength(50)
                            .IsRequired();

                        entity.Property(x => x.Email)
                            .HasMaxLength(254)
                            .IsRequired();

                        entity.Property(x => x.EmailVerificationCodeHash)
                            .HasMaxLength(64);

                        entity.Property(x => x.PasswordResetCodeHash)
                            .HasMaxLength(64);

                        entity.Property(x => x.AccountDeletionCodeHash)
                            .HasMaxLength(64);

                        entity.Property(x => x.AccountDeletionCodeExpiresAtUtc)
                            .HasColumnType("timestamp with time zone");

                        entity.Property(x => x.AccountDeletionCodeSentAtUtc)
                            .HasColumnType("timestamp with time zone");

                        entity.Property(x => x.AccountDeletionFailedAttempts)
                            .HasDefaultValue(0)
                            .IsRequired();

                        entity.Property(x => x.AccountDeletionPasswordFailedAttempts)
                            .HasDefaultValue(0)
                            .IsRequired();

                        entity.Property(x => x.AccountDeletionPasswordLockedUntilUtc)
                            .HasColumnType("timestamp with time zone");

                        entity.Property(x => x.PasswordHash)
                            .IsRequired(false);

                        entity.Property(x => x.GoogleId)
                            .HasMaxLength(100)
                            .IsRequired(false);

                        entity.Property(x => x.CountryCode)
                            .HasMaxLength(2);

                        entity.Property(x => x.CountryChangedAtUtc)
                            .HasColumnType("timestamp with time zone")
                            .IsRequired(false);

                        entity.Property(x => x.TokenVersion)
                            .HasDefaultValue(0)
                            .IsRequired();

                        entity.Property(x => x.NormalizedUsername)
                            .HasMaxLength(50)
                            .HasComputedColumnSql(
                                "lower(\"Username\")",
                                stored: true)
                            .IsRequired();

                        entity.HasIndex(x => x.NormalizedUsername)
                            .HasDatabaseName("IX_Users_NormalizedUsername")
                            .IsUnique();

                        entity.HasIndex(x => x.Email)
                            .IsUnique();

                        entity.HasIndex(x => x.GoogleId)
                            .IsUnique()
                            .HasFilter("\"GoogleId\" IS NOT NULL");
                    });

                    modelBuilder.Entity<RefreshToken>(entity =>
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
                    });

                    // PUZZLE
                    modelBuilder.Entity<Puzzle>(entity =>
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
                    });

                    // DAILY PUZZLE
                    modelBuilder.Entity<DailyPuzzle>(entity =>
                    {
                        entity.HasKey(x => x.Id);

                        // Aynı gün Guest ve Registered için
                        // ayrı ayrı birer bulmaca atanabilir.
                        entity.HasIndex(x => new
                        {
                            x.PuzzleDate,
                            x.Audience
                        })
                        .IsUnique();

                        entity.HasOne(x => x.Puzzle)
                            .WithMany(x => x.DailyPuzzles)
                            .HasForeignKey(x => x.PuzzleId)
                            .OnDelete(DeleteBehavior.Restrict);
                    });

                    // BONUS PUZZLE ASSIGNMENT
                    modelBuilder.Entity<BonusPuzzleAssignment>(entity =>
                    {

                        entity.Property(x => x.HintCount)
                            .HasDefaultValue(0)
                            .IsRequired();

                        entity.Property(x => x.IsScoreDepleted)
                            .HasDefaultValue(false)
                            .IsRequired();

                        entity.Property(x => x.LastHintMoveIndex)
                            .IsRequired(false);


                        entity.HasKey(x => x.Id);

                        entity.Property(x => x.CountryCode)
                            .HasMaxLength(2)
                            .IsRequired(false);

                        // Kullanıcı başına günde yalnızca bir bonus.
                        entity.HasIndex(x => new
                        {
                            x.UserId,
                            x.PuzzleDate
                        })
                        .IsUnique();

                        entity.Property(x => x.CurrentMoveIndex)
                            .HasDefaultValue(1)
                            .IsRequired();

                        entity.Property(x => x.WrongMoves)
                            .HasDefaultValue(0)
                            .IsRequired();

                        entity.Property(x => x.UsedHint)
                            .HasDefaultValue(false)
                            .IsRequired();

                        // Bonus açılana kadar başlangıç zamanı null olabilir.
                        entity.Property(x => x.StartedAtUtc)
                            .IsRequired(false);

                        entity.Property(x => x.IsCompleted)
                            .HasDefaultValue(false)
                            .IsRequired();

                        entity.Property(x => x.CreatedAtUtc)
                            .IsRequired();

                        entity.HasOne(x => x.User)
                            .WithMany()
                            .HasForeignKey(x => x.UserId)
                            .OnDelete(DeleteBehavior.Restrict);

                        entity.HasOne(x => x.Puzzle)
                            .WithMany()
                            .HasForeignKey(x => x.PuzzleId)
                            .OnDelete(DeleteBehavior.Restrict);

                        entity.HasOne(x => x.PuzzleAttempt)
                            .WithMany()
                            .HasForeignKey(x => x.PuzzleAttemptId)
                            .IsRequired(false)
                            .OnDelete(DeleteBehavior.Restrict);
                    });

                    // PUZZLE GAME SESSION
                    modelBuilder.Entity<PuzzleGameSession>(entity =>
                    {

                        entity.Property(x => x.HintCount)
                            .HasDefaultValue(0)
                            .IsRequired();

                        entity.Property(x => x.IsScoreDepleted)
                            .HasDefaultValue(false)
                            .IsRequired();

                        entity.Property(x => x.LastHintMoveIndex)
                            .IsRequired(false);


                        entity.Property(x => x.CompletedScore).HasPrecision(18, 4);
                        entity.HasKey(x => x.Id);

                        entity.Property(x => x.CountryCode)
                            .HasMaxLength(2)
                            .IsRequired(false);

                        entity.Property(x => x.ClientId)
                            .HasMaxLength(100);

                        entity.Property(x => x.CurrentMoveIndex)
                            .HasDefaultValue(1)
                            .IsRequired();

                        entity.Property(x => x.WrongMoves)
                            .HasDefaultValue(0)
                            .IsRequired();

                        entity.Property(x => x.UsedHint)
                            .HasDefaultValue(false)
                            .IsRequired();

                        entity.Property(x => x.IsCompleted)
                            .HasDefaultValue(false)
                            .IsRequired();

                        entity.Property(x => x.StartedAtUtc)
                            .IsRequired();

                        entity.Property(x => x.CreatedAtUtc)
                            .IsRequired();

                        entity.HasOne(x => x.Puzzle)
                            .WithMany()
                            .HasForeignKey(x => x.PuzzleId)
                            .OnDelete(DeleteBehavior.Restrict);

                        entity.HasOne(x => x.User)
                            .WithMany()
                            .HasForeignKey(x => x.UserId)
                            .OnDelete(DeleteBehavior.Restrict);

                        // Kullanıcı ve gün başına tek aktif oturum.
                        entity.HasIndex(x => new
                        {
                            x.UserId,
                            x.PuzzleDate
                        })
                        .IsUnique()
                        .HasFilter("\"UserId\" IS NOT NULL AND \"IsCompleted\" = FALSE");

                        // Misafir kimliği ve gün başına tek aktif oturum.
                        entity.HasIndex(x => new
                        {
                            x.ClientId,
                            x.PuzzleDate
                        })
                        .IsUnique()
                        .HasFilter("\"UserId\" IS NULL AND \"ClientId\" IS NOT NULL AND \"IsCompleted\" = FALSE");
                    });

                    // PUZZLE ATTEMPT
                    modelBuilder.Entity<PuzzleAttempt>(entity =>
                    {

                        entity.Property(x => x.HintCount)
                            .HasDefaultValue(0)
                            .IsRequired();

                        entity.Property(x => x.IsScoreDepleted)
                            .HasDefaultValue(false)
                            .IsRequired();


                        entity.HasKey(x => x.Id);

                        entity.Property(x => x.ClientId)
                            .HasMaxLength(100);

                        entity.HasOne(x => x.Puzzle)
                            .WithMany()
                            .HasForeignKey(x => x.PuzzleId);

                        entity.HasOne(x => x.User)
                            .WithMany(x => x.PuzzleAttempts)
                            .HasForeignKey(x => x.UserId)
                            .OnDelete(DeleteBehavior.SetNull);

                        // Misafir kullanıcıların aynı bulmacayı
                        // birden fazla kez çözmesini engeller.
                        entity.HasIndex(x => new
                        {
                            x.ClientId,
                            x.PuzzleId
                        })
                        .IsUnique()
                        .HasFilter("\"UserId\" IS NULL AND \"ClientId\" IS NOT NULL");

                        // Kayıtlı kullanıcıların aynı bulmacayı
                        // birden fazla kez çözmesini engeller.
                        entity.HasIndex(x => new
                        {
                            x.UserId,
                            x.PuzzleId
                        })
                        .IsUnique()
                        .HasFilter("\"UserId\" IS NOT NULL");

                        // Profil geçmişinde kullanıcı bazlı filtreleme ve
                        // kararlı tarih sıralamasını hızlandırır.
                        entity.HasIndex(x => new
                        {
                            x.UserId,
                            x.SubmittedAtUtc,
                            x.Id
                        })
                        .IsDescending(false, true, true)
                        .HasFilter("\"UserId\" IS NOT NULL");

                        entity.HasIndex(x => x.PlayedOn);

                        entity.HasIndex(x => new
                        {
                            x.CountryCode,
                            x.PlayedOn
                        });

                        entity.Property(x => x.Score)
                            .HasPrecision(18, 4);
                    });

                    // LEADERBOARD CACHE OUTBOX
                    modelBuilder.Entity<LeaderboardCacheOutbox>(entity =>
                    {
                        entity.HasKey(x => x.Id);

                        entity.Property(x => x.ClientId)
                            .HasMaxLength(105)
                            .IsRequired();

                        entity.HasIndex(x => x.PuzzleAttemptId);

                        entity.HasIndex(x => x.UserId);

                        entity.HasIndex(x => x.CreatedAtUtc);

                        entity.HasOne<PuzzleAttempt>()
                            .WithMany()
                            .HasForeignKey(x => x.PuzzleAttemptId)
                            .IsRequired(false)
                            .OnDelete(DeleteBehavior.Restrict);

                        entity.HasOne<User>()
                            .WithMany()
                            .HasForeignKey(x => x.UserId)
                            .OnDelete(DeleteBehavior.SetNull);
                    });

                    // LEADERBOARD CACHE OUTBOX DELIVERY
                    modelBuilder.Entity<LeaderboardCacheOutboxDelivery>(entity =>
                    {
                        entity.HasKey(x => x.Id);

                        entity.Property(x => x.TargetClientId)
                            .HasMaxLength(105)
                            .IsRequired();

                        entity.Property(x => x.IsRemoval)
                            .HasDefaultValue(false)
                            .IsRequired();

                        entity.Property(x => x.Period)
                            .HasMaxLength(10)
                            .IsRequired();

                        entity.Property(x => x.PeriodKey)
                            .HasMaxLength(20)
                            .IsRequired();

                        entity.Property(x => x.CountryCode)
                            .HasMaxLength(2);

                        entity.Property(x => x.CacheKey)
                            .HasMaxLength(300)
                            .IsRequired();

                        entity.Property(x => x.LastError)
                            .HasMaxLength(2000);

                        entity.Property(x => x.LockedBy)
                            .HasMaxLength(100);

                        entity.HasOne(x => x.Outbox)
                            .WithMany(x => x.Deliveries)
                            .HasForeignKey(x => x.OutboxId)
                            .OnDelete(DeleteBehavior.Cascade);

                        entity.HasIndex(x => new
                        {
                            x.Status,
                            x.NextRetryAtUtc,
                            x.CreatedAtUtc
                        });

                        entity.HasIndex(x => x.TargetUserId);

                        entity.HasOne<User>()
                            .WithMany()
                            .HasForeignKey(x => x.TargetUserId)
                            .OnDelete(DeleteBehavior.SetNull);

                        entity.HasIndex(x => new
                        {
                            x.OutboxId,
                            x.TargetClientId,
                            x.IsRemoval,
                            x.Period,
                            x.PeriodKey
                        })
                        .IsUnique()
                        .HasFilter("\"CountryCode\" IS NULL");

                        entity.HasIndex(x => new
                        {
                            x.OutboxId,
                            x.TargetClientId,
                            x.IsRemoval,
                            x.Period,
                            x.PeriodKey,
                            x.CountryCode
                        })
                        .IsUnique()
                        .HasFilter("\"CountryCode\" IS NOT NULL");

                        entity.Property(x => x.TotalScore)
                            .HasPrecision(18, 4);
                    });

                    // LEADERBOARD SCORE
                    modelBuilder.Entity<LeaderboardScore>(entity =>
                    {
                        entity.HasKey(x => x.Id);

                        entity.Property(x => x.ClientId)
                            .HasMaxLength(105)
                            .IsRequired();

                        entity.Property(x => x.Period)
                            .HasMaxLength(10)
                            .IsRequired();

                        entity.Property(x => x.PeriodKey)
                            .HasMaxLength(20)
                            .IsRequired();

                        entity.Property(x => x.CountryCode)
                            .HasMaxLength(2);

                        entity.Property(x => x.Revision)
                            .HasDefaultValue(0L)
                            .IsRequired();

                        // Global leaderboard benzersizliği.
                        entity.HasIndex(x => new
                        {
                            x.ClientId,
                            x.Period,
                            x.PeriodKey
                        })
                        .IsUnique()
                        .HasFilter("\"CountryCode\" IS NULL");

                        // Ülke leaderboard benzersizliği.
                        entity.HasIndex(x => new
                        {
                            x.ClientId,
                            x.Period,
                            x.PeriodKey,
                            x.CountryCode
                        })
                        .IsUnique()
                        .HasFilter("\"CountryCode\" IS NOT NULL");

                        entity.HasIndex(x => new
                        {
                            x.Period,
                            x.PeriodKey,
                            x.CountryCode,
                            x.TotalScore,
                            x.SolvedCount
                        });

                        entity.HasIndex(x => new
                        {
                            x.UserId,
                            x.Period,
                            x.PeriodKey,
                            x.CountryCode
                        });

                        entity.HasOne<User>()
                            .WithMany()
                            .HasForeignKey(x => x.UserId)
                            .OnDelete(DeleteBehavior.SetNull);

                        entity.Property(x => x.TotalScore)
                            .HasPrecision(18, 4);
                    });
                }
            }
        }
