namespace DailyChessPuzzleApi.DTOs.Rush;

public sealed record RushHistoryResponse(
    int Page,
    int PageSize,
    int TotalCount,
    IReadOnlyList<RushHistoryEntry> Entries);