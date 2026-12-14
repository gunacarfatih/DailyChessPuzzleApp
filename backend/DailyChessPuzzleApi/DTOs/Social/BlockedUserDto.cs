namespace DailyChessPuzzleApi.DTOs.Social;

public sealed record BlockedUserDto(
    SocialUserDto User,
    DateTime BlockedAtUtc);