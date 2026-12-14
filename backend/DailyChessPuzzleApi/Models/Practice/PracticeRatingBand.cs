namespace DailyChessPuzzleApi.Models.Practice;

public readonly record struct PracticeRatingBand(
    int MinimumRating,
    int MaximumRating);