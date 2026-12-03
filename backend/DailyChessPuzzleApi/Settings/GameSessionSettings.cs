namespace DailyChessPuzzleApi.Settings;

public sealed class GameSessionSettings
{
    public const string SectionName = "GameSession";

    public string KeyPrefix { get; set; }
        = "checkrix:game-session:v1";

    public int DailySessionTtlHours { get; set; } = 48;

    public int BonusSessionTtlHours { get; set; } = 24;

    public int FinalizedSessionTtlHours { get; set; } = 24;

    public int MaxOperationsPerSession { get; set; } = 1000;

    public int MaxOperationResponseBytes { get; set; } = 16384;
}