using DailyChessPuzzleApi.DTOs.Messaging;

namespace DailyChessPuzzleApi.Services.Messaging;

public interface IConversationService
{
    Task<ConversationResponse> OpenAsync(
        int userId,
        int targetUserId,
        CancellationToken cancellationToken = default);

    Task<ConversationResponse> GetAsync(
        int userId,
        Guid conversationId,
        CancellationToken cancellationToken = default);
}