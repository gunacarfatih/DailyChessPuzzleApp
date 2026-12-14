using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Models.Messaging;

namespace DailyChessPuzzleApi.Services.Messaging;

public static class MessageMapper
{
    public static MessageResponse Map(
        Message message,
        int viewerId)
    {
        var deleted =
            message.DeletedForEveryoneAtUtc.HasValue;

        return new MessageResponse(
            message.Id,
            message.ConversationId,
            message.ClientMessageId,
            message.Sequence,
            message.Type,
            deleted ? null : message.Content,
            deleted ? null : message.SystemPayloadJson,
            message.SenderId == viewerId,
            message.SenderId is null,
            message.CreatedAtUtc,
            message.EditedAtUtc,
            message.DeletedForEveryoneAtUtc,
            message.Version);
    }
}