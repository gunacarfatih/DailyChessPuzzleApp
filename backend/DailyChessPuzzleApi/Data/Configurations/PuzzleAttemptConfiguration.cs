using DailyChessPuzzleApi.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace DailyChessPuzzleApi.Data.Configurations
{
    public sealed class PuzzleAttemptConfiguration
        : IEntityTypeConfiguration<PuzzleAttempt>
    {
        public void Configure(EntityTypeBuilder<PuzzleAttempt> entity)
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
        }
    }
}
