namespace DailyChessPuzzleApi.Settings;

public sealed class PuzzleCacheSettings
{
    public const string SectionName = "PuzzleCache";

    public int MaxEntries { get; set; } = 10_000;

    public int SlidingExpirationMinutes { get; set; } = 30;

    public int AbsoluteExpirationMinutes { get; set; } = 120;
}