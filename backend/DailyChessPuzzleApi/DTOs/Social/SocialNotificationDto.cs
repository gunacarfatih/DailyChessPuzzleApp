using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.DTOs.Social;

public sealed record SocialNotificationDto(
    SocialNotificationType Type,
    DateTime TimestampUtc);