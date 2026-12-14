namespace DailyChessPuzzleApi.Settings;

public sealed class SocialSettings
{
    public const string SectionName = "Social";

    public bool Enabled { get; set; } = false;

    public int MaximumFriends { get; set; } = 500;

    public int MaximumOutgoingPendingRequests { get; set; } = 50;

    public int FriendRequestExpirationDays { get; set; } = 30;

    public int RejectedRequestCooldownDays { get; set; } = 7;

    public int MaximumSearchPageSize { get; set; } = 50;

    public int MaximumReportDescriptionLength { get; set; } = 1000;

    public int ReportCooldownHours { get; set; } = 24;

    public int PresenceTtlSeconds { get; set; } = 90;

    public int PresenceHeartbeatSeconds { get; set; } = 30;
}