using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations
{
    public sealed class UserConfiguration
        : IEntityTypeConfiguration<User>
    {
        public void Configure(EntityTypeBuilder<User> entity)
        {
            entity.Property(x => x.PendingEmail)
            .HasMaxLength(254);

            entity.Property(x => x.EmailChangeCodeHash)
            .HasMaxLength(64);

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
        }
    }
}
