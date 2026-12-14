using DailyChessPuzzleApi.DTOs.Social;

namespace DailyChessPuzzleApi.Services.Social;

public interface IFriendRequestService
{
    Task<FriendRequestResponse> SendAsync(
        int senderId,
        int recipientId,
        CancellationToken cancellationToken = default);

    Task<FriendRequestResponse> AcceptAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default);

    Task<FriendRequestResponse> RejectAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default);

    Task<FriendRequestResponse> CancelAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default);
}