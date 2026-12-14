namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record ConversationReceiptResponse(
    Guid ConversationId,
    long LastDeliveredSequence,
    long LastReadSequence,
    long OtherLastDeliveredSequence,
    long OtherLastReadSequence,
    long LastMessageSequence);