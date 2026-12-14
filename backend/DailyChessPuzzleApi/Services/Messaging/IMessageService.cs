using DailyChessPuzzleApi.DTOs.Messaging;

namespace DailyChessPuzzleApi.Services.Messaging;

public interface IMessageService
{
    Task<SendMessageResponse> SendAsync(
        int userId,
        Guid conversationId,
        SendMessageRequest request,
        CancellationToken cancellationToken = default);

    Task<MessageHistoryResponse> GetHistoryAsync(
        int userId,
        Guid conversationId,
        long? beforeSequence = null,
        int pageSize = 50,
        CancellationToken cancellationToken = default);
}