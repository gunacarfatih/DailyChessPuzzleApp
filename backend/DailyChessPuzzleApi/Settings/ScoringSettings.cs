
namespace DailyChessPuzzleApi.Settings
{
    public class ScoringSettings
    {
        public const string SectionName = "Scoring";

        // Temel puan sınırları.
        public decimal MaximumScore { get; set; } = 1000m;

        public decimal MinimumSuccessfulScore { get; set; } = 0m;

        // Referans süre hesaplaması.
        public decimal BaseReferenceTimeSeconds { get; set; } = 20m;

        // Rating normalizasyonu.
        public int MinimumRating { get; set; } = 800;

        public int MaximumRating { get; set; } = 3200;

        public int ReferenceRating { get; set; } = 800;

        public decimal RatingScale { get; set; } = 1600m;

        // Ceza katsayıları.
        public decimal TimePenaltyCoefficient { get; set; } = 150m;

        public decimal WrongMovePenaltyCoefficient { get; set; } = 50m;

        public decimal HintPenaltyCoefficient { get; set; } = 75m;

        public decimal HintRatioPenaltyCoefficient { get; set; } = 500m;

        // Rakip hamlesi animasyon telafisi.
        public int OpponentAnimationCompensationMilliseconds
        {
            get;
            set;
        } = 350;

        // Sunucu işlem süresi telafisi.
        public int MaximumServerCompensationPerRequestMilliseconds
        {
            get;
            set;
        } = 250;

        public int MaximumServerCompensationPerSessionMilliseconds
        {
            get;
            set;
        } = 2000;

        // Bonus bulmaca süre sınırı.
        public int BonusTimeLimitSeconds { get; set; } = 300;

        // Nihai puan hassasiyeti.
        public int ScoreDecimalPlaces { get; set; } = 4;
    }
}
