namespace DailyChessPuzzleApi.Settings;

public sealed class PracticeSettings
{
    public bool Enabled { get; set; } = false;

    public const string SectionName = "Practice";

    public int SessionIdleTtlHours { get; set; } = 168;

    public int CompletedSessionTtlHours { get; set; } = 24;

    public int MaximumSelectedThemes { get; set; } = 10;

    public int MaximumThemeLength { get; set; } = 64;
}