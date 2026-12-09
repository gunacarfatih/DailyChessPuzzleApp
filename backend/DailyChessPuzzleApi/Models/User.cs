namespace DailyChessPuzzleApi.Models
{
    public class User
    {
        public int Id { get; set; }

        public string Username { get; set; } = string.Empty;

        public string NormalizedUsername { get; private set; } = string.Empty;

        public string FirstName { get; set; } = string.Empty;

        public string LastName { get; set; } = string.Empty;

        public string Email { get; set; } = string.Empty;

        public bool EmailVerified { get; set; }

        public string? PendingEmail { get; set; }
        public string? EmailChangeCodeHash { get; set; }
        public DateTime? EmailChangeCodeExpiresAtUtc { get; set; }
        public DateTime? EmailChangeLastSentAtUtc { get; set; }
        public int EmailChangeFailedAttempts { get; set; }
        public int EmailChangeSendCount { get; set; }

        public int LegacyVerificationSendCount { get; set; }
        public DateTime? LegacyVerificationWindowStartedAtUtc { get; set; }
        public DateTime? LegacyVerificationLastSentAtUtc { get; set; }
        public DateTime? EmailChangeWindowStartedAtUtc { get; set; }

        public string? EmailVerificationCodeHash { get; set; }

        public DateTime? EmailVerificationCodeExpiresAtUtc { get; set; }

        public int EmailVerificationFailedAttempts { get; set; }

        public string? PasswordResetCodeHash { get; set; }

        public DateTime? PasswordResetCodeExpiresAtUtc { get; set; }

        public int PasswordResetFailedAttempts { get; set; }

        // Hesap silme doğrulama bilgileri.
        public string? AccountDeletionCodeHash { get; set; }

        public DateTime? AccountDeletionCodeExpiresAtUtc { get; set; }

        public DateTime? AccountDeletionCodeSentAtUtc { get; set; }

        public int AccountDeletionFailedAttempts { get; set; }

        public int AccountDeletionPasswordFailedAttempts { get; set; }

        public DateTime? AccountDeletionPasswordLockedUntilUtc { get; set; }

        // Normal kayıt olan kullanıcılarda parola hash'i bulunur.
        // Google ile kayıt olan kullanıcılarda null olur.
        public string? PasswordHash { get; set; }

        // Google hesabının benzersiz kullanıcı kimliği (sub).
        public string? GoogleId { get; set; }

        // ISO 3166-1 alpha-2 ülke kodu (TR, DE, US vb.).
        public string? CountryCode { get; set; }

        // Son başarılı ülke atamasının veya değişikliğinin UTC zamanı.
        // Ülke değiştirme işlemi 24 saatte bir yapılabilir.
        public DateTime? CountryChangedAtUtc { get; set; }

        // Şifre gibi güvenlik bilgileri değiştiğinde artırılır.
        // Eski JWT access token'larının reddedilmesini sağlar.
        public int TokenVersion { get; set; }

        public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;

        public DateTime? UpdatedAtUtc { get; set; }

        // Kullanıcının çözdüğü bulmaca denemeleri.
        public ICollection<PuzzleAttempt> PuzzleAttempts { get; set; }
            = new List<PuzzleAttempt>();
    }
}