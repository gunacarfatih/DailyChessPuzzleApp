using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.DTOs.Social;

public sealed record SocialPresenceDto(
    SocialPresenceStatus Status,
    DateTime? LastSeenAtUtc);