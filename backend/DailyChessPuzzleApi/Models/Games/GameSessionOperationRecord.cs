namespace DailyChessPuzzleApi.Models.Games;

public sealed class GameSessionOperationRecord
{
    public Guid OperationId { get; init; }

    public string RequestFingerprint { get; init; }
        = string.Empty;

    public long AppliedVersion { get; init; }

    public string ResponseJson { get; init; }
        = string.Empty;

    public DateTime ProcessedAtUtc { get; init; }
}