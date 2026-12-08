
namespace DailyChessPuzzleApi.Models.Games;

public sealed class GameSession
{
    // PostgreSQL oturum veya bonus atama kimliği.
    public int Id { get; set; }

    // Daily veya Bonus.
    public GameSessionType Type { get; set; }

    // Oturumun mevcut durumu.
    public GameSessionStatus Status { get; set; }
        = GameSessionStatus.Active;

    public int PuzzleId { get; set; }

    // Kullanıcı kimlik bilgileri.
    public int? UserId { get; set; }

    public string? ClientId { get; set; }

    // Oturum başlangıcında sabitlenen ülke.
    public string? CountryCode { get; set; }

    public DateOnly PuzzleDate { get; set; }

    // Oyun ilerleme bilgileri.
    public int CurrentMoveIndex { get; set; } = 1;

    public int WrongMoves { get; set; }

    public bool UsedHint { get; set; }

    public int HintCount { get; set; }

    public bool IsScoreDepleted { get; set; }

    public int? LastHintMoveIndex { get; set; }

    // Eş zamanlı güncelleme kontrolü.
    public long Version { get; set; }

    // Oyun zaman bilgileri.
    public DateTime StartedAtUtc { get; set; }

    public DateTime? CompletedAtUtc { get; set; }

    // Daily için null, Bonus için süre sınırı.
    public DateTime? DeadlineUtc { get; set; }

    // Animasyon ve sunucu süresi telafileri.
    public int CompensatedOpponentMoves { get; set; }

    public long ServerCompensationMilliseconds { get; set; }

    public DateTime? NextMoveAllowedAtUtc { get; set; }

    // Puanlama zaman bilgileri.
    public long? TotalElapsedMilliseconds { get; set; }

    public long? AnimationCompensationMilliseconds { get; set; }

    public long? AdjustedElapsedMilliseconds { get; set; }

    // Sonuç bilgileri.
    public decimal? CompletedScore { get; set; }

    public int? PuzzleAttemptId { get; set; }

    // Redis saklama süresinin bitiş zamanı.
    // Kalıcı kayıt bekleyen oturumlarda null olabilir.
    public DateTime? ExpiresAtUtc { get; set; }

    public DateTime CreatedAtUtc { get; set; }

    public DateTime UpdatedAtUtc { get; set; }

    // Hesaplanan yardımcı özellikler.
    public bool CanUseHint =>
        Status == GameSessionStatus.Active &&
        LastHintMoveIndex != CurrentMoveIndex;

    public bool IsSolved => CompletedAtUtc.HasValue && !IsScoreDepleted;

    public bool IsFinalized =>
        Status == GameSessionStatus.Finalized;

    public bool IsGuest => !UserId.HasValue;

    public bool IsRegistered => UserId.HasValue;
}
