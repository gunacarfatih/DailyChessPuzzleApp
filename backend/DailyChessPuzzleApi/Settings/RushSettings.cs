namespace DailyChessPuzzleApi.Settings;

public sealed class RushSettings
{
    public const string SectionName = "Rush";

    public int[] AllowedDurationSeconds { get; set; } = [180, 300];

    public int MaximumWrongMoves { get; set; } = 3;

    public int MaximumWrongMovesFiveMinutes { get; set; } = 5;

    public int InitialRating { get; set; } = 800;

    public int MaximumRating { get; set; } = 3200;

    public int RatingStep { get; set; } = 200;

    public int SolvesPerLevel { get; set; } = 5;

    public bool AllowLowerRatingFallback { get; set; } = true;
}