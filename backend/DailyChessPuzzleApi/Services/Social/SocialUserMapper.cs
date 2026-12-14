using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Services.Interfaces;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class SocialUserMapper(
    IPublicIdService publicIds)
{
    public SocialUserDto Map(
        int userId,
        string username,
        string? countryCode)
    {
        return new SocialUserDto(
            publicIds.Generate(userId),
            username,
            countryCode);
    }
}