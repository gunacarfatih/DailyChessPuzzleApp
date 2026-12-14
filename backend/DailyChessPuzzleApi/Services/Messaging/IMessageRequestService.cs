using DailyChessPuzzleApi.DTOs.Messaging;

namespace DailyChessPuzzleApi.Services.Messaging;

public interface IMessageRequestService
{
    Task<MessageRequestResponse> AcceptAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default);

    Task<MessageRequestResponse> RejectAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default);

    Task<MessageRequestResponse> CancelAsync(
        int userId,
        Guid requestId,
        CancellationToken cancellationToken = default);
}