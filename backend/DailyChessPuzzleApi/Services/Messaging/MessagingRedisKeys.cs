namespace DailyChessPuzzleApi.Services.Messaging;

public static class MessagingRedisKeys
{
    public static string Typing(
        string prefix,
        Guid conversationId,
        int userId)
    {
        return $"{prefix}:messaging:{{{conversationId:N}}}:typing:{userId}";
    }
}