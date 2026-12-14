namespace DailyChessPuzzleApi.Models.Practice;

public sealed record PracticeOperationRecord(
    Guid OperationId,
    string Fingerprint,
    long AppliedVersion,
    string ResponseJson);