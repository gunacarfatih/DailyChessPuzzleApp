namespace DailyChessPuzzleApi.Models.Messaging;

public enum MessagingEventType
{
    MessageCreated = 1,
    MessageEdited = 2,
    MessageDeleted = 3,
    ReceiptChanged = 4,
    MessageRequestChanged = 5,
    ConversationChanged = 6,
    TypingChanged = 7,
    UnreadCountChanged = 8
}