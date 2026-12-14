using DailyChessPuzzleApi.DTOs.Messaging;

namespace DailyChessPuzzleApi.Services.Messaging;

public interface IMessageReceiptService
{
    Task<ConversationReceiptResponse> GetAsync(
        int userId,
        Guid conversationId,
        CancellationToken cancellationToken = default);

    Task<ConversationReceiptResponse> MarkDeliveredAsync(
        int userId,
        Guid conversationId,
        long sequence,
        CancellationToken cancellationToken = default);

    Task<ConversationReceiptResponse> MarkReadAsync(
        int userId,
        Guid conversationId,
        long sequence,
        CancellationToken cancellationToken = default);
}