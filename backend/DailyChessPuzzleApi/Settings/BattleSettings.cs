namespace DailyChessPuzzleApi.Settings;

public sealed class BattleSettings
{
    public const string SectionName = "Battle";

    public bool Enabled { get; set; } = false;

    public int[] AllowedDurationSeconds { get; set; } =
        [180, 300];

    public int InitialPlayerRating { get; set; } = 1200;

    public int EloKFactor { get; set; } = 32;

    public int FriendlyEloKFactor { get; set; } = 16;

    public int MaximumDailyRankedFriendlyMatches { get; set; } = 3;

    public int MinimumPuzzleRating { get; set; } = 800;

    public int MaximumPuzzleRating { get; set; } = 3200;

    public int PuzzleRatingStep { get; set; } = 200;

    public int PuzzlesPerLevel { get; set; } = 5;

    public decimal PuzzleScoreDivisor { get; set; } = 8m;

    public decimal WrongMovePenaltyRatio { get; set; } = 0.25m;

    public decimal SkipPenaltyRatio { get; set; } = 0.50m;

    public int InitialMatchmakingRatingRange { get; set; } = 100;

    public int MaximumMatchmakingRatingRange { get; set; } = 500;

    public int MatchmakingRatingRangeStep { get; set; } = 100;

    public int MatchmakingExpansionSeconds { get; set; } = 10;

    public int ReconnectGraceSeconds { get; set; } = 30;

    public int InvitationExpirationSeconds { get; set; } = 60;

    public int ScoreDecimalPlaces { get; set; } = 4;
}