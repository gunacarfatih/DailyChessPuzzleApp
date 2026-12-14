namespace DailyChessPuzzleApi.Models.Battle;

public sealed record BattleOperationRecord(
    Guid OperationId,
    int UserId,
    string Fingerprint,
    long AppliedVersion,
    string ResponseJson);