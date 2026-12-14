namespace DailyChessPuzzleApi.Models.Rush;

public readonly record struct RushRatingBand(
    int MinimumRating,
    int MaximumRating,
    bool IncludeMaximum);