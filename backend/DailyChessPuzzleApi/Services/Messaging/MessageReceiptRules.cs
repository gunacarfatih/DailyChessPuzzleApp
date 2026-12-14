using DailyChessPuzzleApi.Models.Messaging;

namespace DailyChessPuzzleApi.Services.Messaging;

public static class MessageReceiptRules
{
    public static bool IsValidSequence(
        long sequence,
        long lastMessageSequence)
    {
        return sequence >= 0 &&
            sequence <= lastMessageSequence;
    }

    public static long Advance(
        long current,
        long requested)
    {
        return Math.Max(current, requested);
    }

    public static MessageDeliveryStatus GetStatus(
        long messageSequence,
        long deliveredSequence,
        long readSequence)
    {
        if (messageSequence <= readSequence)
            return MessageDeliveryStatus.Read;

        if (messageSequence <= deliveredSequence)
            return MessageDeliveryStatus.Delivered;

        return MessageDeliveryStatus.Sent;
    }
}