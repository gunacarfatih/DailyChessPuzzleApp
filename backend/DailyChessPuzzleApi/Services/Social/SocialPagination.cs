using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Exceptions;

namespace DailyChessPuzzleApi.Services.Social;

public static class SocialPagination
{
    public static void Validate(
        int page,
        int pageSize,
        int maximumPageSize = 50)
    {
        if (page < 1 ||
            page > 10000 ||
            pageSize < 1 ||
            pageSize > maximumPageSize)
        {
            throw new AppException(
                400, "INVALID_SOCIAL_PAGINATION");
        }
    }

    public static SocialPage<T> Create<T>(
        List<T> items,
        int page,
        int pageSize)
    {
        var hasNext = items.Count > pageSize;

        return new SocialPage<T>(
            page,
            pageSize,
            hasNext,
            items.Take(pageSize).ToArray());
    }
}