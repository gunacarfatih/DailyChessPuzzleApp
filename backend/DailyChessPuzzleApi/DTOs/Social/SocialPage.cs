namespace DailyChessPuzzleApi.DTOs.Social;

public sealed record SocialPage<T>(
    int Page,
    int PageSize,
    bool HasNextPage,
    IReadOnlyList<T> Items);