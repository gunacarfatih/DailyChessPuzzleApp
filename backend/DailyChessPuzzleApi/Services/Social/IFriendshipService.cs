using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.Services.Social;

public interface IFriendshipService
{
    Task RemoveAsync(
        int userId,
        int friendId,
        CancellationToken cancellationToken = default);

    Task BlockAsync(
        int userId,
        int targetUserId,
        CancellationToken cancellationToken = default);

    Task UnblockAsync(
        int userId,
        int targetUserId,
        CancellationToken cancellationToken = default);

    Task<IReadOnlyList<BlockedUserEntry>> GetBlockedUsersAsync(
        int userId,
        int page = 1,
        int pageSize = 20,
        CancellationToken cancellationToken = default);

    Task<SocialRelationshipResponse> GetRelationshipAsync(
        int userId,
        int targetUserId,
        CancellationToken cancellationToken = default);
}