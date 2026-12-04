
using System.ComponentModel.DataAnnotations;

namespace DailyChessPuzzleApi.DTOs
{
    public class PuzzleMoveRequest : IValidatableObject
    {
        // Günlük puzzle oturumu için zorunludur.
        // Bonus puzzle akışında kullanılmaz.
        [Range(1, int.MaxValue)]
        public int? SessionId { get; set; }

        [StringLength(100, MinimumLength = 1)]
        public string? ClientId { get; set; }

        [Required]
        [StringLength(10, MinimumLength = 4)]
        public string Uci { get; set; } = string.Empty;

        // İstemcinin hamleyi gönderdiği sıradaki hamle indeksi.
        [Range(0, int.MaxValue)]
        public int? ExpectedMoveIndex { get; set; }

        // Tekrarlanan isteklerin yeniden işlenmesini önler.
        // Eski istemcilerle uyumluluk için opsiyoneldir.
        public Guid? OperationId { get; set; }

        public IEnumerable<ValidationResult> Validate(
            ValidationContext validationContext)
        {
            if (OperationId == Guid.Empty)
            {
                yield return new ValidationResult(
                    "OperationId cannot be empty.",
                    new[] { nameof(OperationId) });
            }
        }
    }
}
