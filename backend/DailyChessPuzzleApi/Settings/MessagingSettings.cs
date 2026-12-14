namespace DailyChessPuzzleApi.Settings;

public sealed class MessagingSettings
{
    public const string SectionName = "Messaging";

    public bool Enabled { get; set; } = false;

    public int MaximumMessageLength { get; set; } = 1000;

    public int EditWindowMinutes { get; set; } = 15;

    public int DeleteForEveryoneWindowMinutes { get; set; } = 15;

    public int MaximumMessagesPerMinute { get; set; } = 30;

    public int MaximumHistoryPageSize { get; set; } = 50;

    public int MaximumPendingMessagesPerRequest { get; set; } = 1;

    public int RejectedRequestCooldownDays { get; set; } = 7;

    public int TypingIndicatorTtlSeconds { get; set; } = 5;

    public int MaximumReportDescriptionLength { get; set; } = 1000;
}