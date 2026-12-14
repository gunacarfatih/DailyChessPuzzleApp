using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Models.Messaging;

namespace DailyChessPuzzleApi.Services.Messaging;

public static class ConversationMapper
{
    public static ConversationResponse Map(
        Conversation conversation,
        MessagingAccessResult access)
    {
        return new ConversationResponse(
            conversation.Id,
            conversation.Status,
            conversation.LastMessageSequence,
            conversation.CreatedAtUtc,
            conversation.UpdatedAtUtc,
            conversation.LastMessageAtUtc,
            access == MessagingAccessResult.Direct &&
                conversation.Status != ConversationStatus.Closed,
            access == MessagingAccessResult.RequestRequired &&
                conversation.Status == ConversationStatus.Pending);
    }
}