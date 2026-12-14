namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record UnreadMessagesResponse(
    long UnreadMessages,
    int UnreadConversations,
    int PendingMessageRequests);