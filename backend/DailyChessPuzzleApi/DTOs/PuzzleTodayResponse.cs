
namespace DailyChessPuzzleApi.DTOs
{
    public class PuzzleTodayResponse
    {
        public int Id { get; set; }

        public string Difficulty { get; set; } = string.Empty;

        public bool IsSolved { get; set; }

        public bool IsScoreDepleted { get; set; }

        public bool HasRecordedAttempt { get; set; }

        public int? ResettableSessionId { get; set; }

        public decimal? PreviousScore { get; set; }
    }
}
