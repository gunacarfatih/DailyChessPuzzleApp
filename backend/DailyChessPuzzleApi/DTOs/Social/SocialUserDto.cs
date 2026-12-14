namespace DailyChessPuzzleApi.DTOs.Social;

public sealed record SocialUserDto(
    string PublicId,
    string Username,
    string? CountryCode);