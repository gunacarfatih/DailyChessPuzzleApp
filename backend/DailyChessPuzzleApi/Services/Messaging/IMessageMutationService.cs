using DailyChessPuzzleApi.DTOs.Messaging;

namespace DailyChessPuzzleApi.Services.Messaging;

public interface IMessageMutationService
{
    Task<MessageResponse> EditAsync(
        int userId,
        Guid conversationId,
        Guid messageId,
        EditMessageRequest request,
        CancellationToken cancellationToken = default);

    Task<MessageDeletionResponse> DeleteForEveryoneAsync(
        int userId,
        Guid conversationId,
        Guid messageId,
        DeleteMessageRequest request,
        CancellationToken cancellationToken = default);

    Task<MessageDeletionResponse> DeleteForSelfAsync(
        int userId,
        Guid conversationId,
        Guid messageId,
        CancellationToken cancellationToken = default);

    Task<ClearConversationResponse> ClearConversationAsync(
        int userId,
        Guid conversationId,
        CancellationToken cancellationToken = default);
}