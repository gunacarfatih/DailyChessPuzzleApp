namespace DailyChessPuzzleApi.Models.Rush;

public sealed record RushOperationRecord(
    Guid OperationId,
    string Fingerprint,
    long AppliedVersion,
    string ResponseJson);