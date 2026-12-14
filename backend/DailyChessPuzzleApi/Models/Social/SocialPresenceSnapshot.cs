namespace DailyChessPuzzleApi.Models.Social;

public sealed record SocialPresenceSnapshot(
    SocialPresenceStatus Status,
    DateTime? LastSeenAtUtc);