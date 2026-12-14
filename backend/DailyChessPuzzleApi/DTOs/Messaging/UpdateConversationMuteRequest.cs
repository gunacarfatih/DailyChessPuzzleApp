namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed class UpdateConversationMuteRequest
{
    public bool IsMuted { get; set; }

    public DateTimeOffset? MutedUntilUtc { get; set; }
}