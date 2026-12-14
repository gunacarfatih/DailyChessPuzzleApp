namespace DailyChessPuzzleApi.Services.Messaging;

public interface IMessageTypingStore
{
    Task<bool> SetAsync(
        Guid conversationId,
        int userId,
        bool isTyping);

    Task<bool> GetAsync(
        Guid conversationId,
        int userId);
}