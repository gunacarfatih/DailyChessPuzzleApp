namespace DailyChessPuzzleApi.Models.Battle;

public readonly record struct BattleRatingBand(
    int MinimumRating,
    int MaximumRating,
    bool IncludeMaximum);