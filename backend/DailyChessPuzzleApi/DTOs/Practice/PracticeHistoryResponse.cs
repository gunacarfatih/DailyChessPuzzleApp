namespace DailyChessPuzzleApi.DTOs.Practice;

public sealed record PracticeHistoryResponse(
    int Page,
    int PageSize,
    int TotalCount,
    bool HasNextPage,
    IReadOnlyList<PracticeHistoryItem> Items);