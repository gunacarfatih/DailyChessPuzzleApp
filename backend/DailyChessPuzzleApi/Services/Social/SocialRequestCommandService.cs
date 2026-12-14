using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Models.Social;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class SocialRequestCommandService(
    ApplicationDbContext context,
    IFriendRequestService requests,
    ISocialNotificationPublisher notifications)
{
    public Task<FriendRequestResponse> AcceptAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default)
    {
        return RespondAsync(
            userId,
            requestId,
            FriendRequestStatus.Accepted,
            cancellationToken);
    }

    public Task<FriendRequestResponse> RejectAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default)
    {
        return RespondAsync(
            userId,
            requestId,
            FriendRequestStatus.Rejected,
            cancellationToken);
    }

    public Task<FriendRequestResponse> CancelAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default)
    {
        return RespondAsync(
            userId,
            requestId,
            FriendRequestStatus.Cancelled,
            cancellationToken);
    }

    private async Task<FriendRequestResponse> RespondAsync(
        int userId,
        Guid requestId,
        FriendRequestStatus status,
        CancellationToken cancellationToken)
    {
        var result = status switch
        {
            FriendRequestStatus.Accepted =>
                await requests.AcceptAsync(
                    userId, requestId, cancellationToken),

            FriendRequestStatus.Rejected =>
                await requests.RejectAsync(
                    userId, requestId, cancellationToken),

            FriendRequestStatus.Cancelled =>
                await requests.CancelAsync(
                    userId, requestId, cancellationToken),

            _ => throw new ArgumentOutOfRangeException(
                nameof(status))
        };

        var pair = await context.FriendRequests
            .AsNoTracking()
            .Where(x => x.Id == requestId)
            .Select(x => new
            {
                x.SenderId,
                x.RecipientId
            })
            .SingleOrDefaultAsync(cancellationToken);

        if (pair is not null)
        {
            await notifications.PublishPairAsync(
                pair.SenderId,
                pair.RecipientId,
                SocialNotificationType.FriendRequestsChanged,
                cancellationToken);

            if (status == FriendRequestStatus.Accepted)
            {
                await notifications.PublishPairAsync(
                    pair.SenderId,
                    pair.RecipientId,
                    SocialNotificationType.FriendsChanged,
                    cancellationToken);
            }
        }

        return result;
    }
}