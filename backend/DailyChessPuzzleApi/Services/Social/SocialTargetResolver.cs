using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Services.Interfaces;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class SocialTargetResolver(
    SocialUserDirectory directory,
    IPublicIdService publicIds)
{
    public async Task<int> ResolveAsync(
        SocialTargetRequest target,
        CancellationToken cancellationToken = default)
    {
        if (target is null)
        {
            throw new AppException(
                400, "INVALID_SOCIAL_TARGET");
        }

        var userId = await directory.ResolveUsernameAsync(
            target.Username,
            cancellationToken);

        if (!string.Equals(
                publicIds.Generate(userId),
                target.PublicId,
                StringComparison.Ordinal))
        {
            throw new AppException(
                404, "SOCIAL_USER_NOT_FOUND");
        }

        return userId;
    }
}