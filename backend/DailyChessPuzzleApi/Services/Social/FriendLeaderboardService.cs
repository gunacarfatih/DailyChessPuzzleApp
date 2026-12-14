using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Exceptions;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class FriendLeaderboardService(
    FriendDailyLeaderboardService daily,
    FriendRushLeaderboardService rush)
{
    public Task<FriendLeaderboardResponse> GetAsync(
        int userId,
        string? mode,
        string? period,
        int? durationSeconds = null,
        int limit = 100,
        CancellationToken cancellationToken = default)
    {
        var normalizedMode = string.IsNullOrWhiteSpace(mode)
            ? "daily"
            : mode.Trim().ToLowerInvariant();

        FriendLeaderboardRanking.ValidateLimit(limit);

        if (normalizedMode == "daily" &&
            durationSeconds.HasValue)
        {
            throw new AppException(
                400, "INVALID_LEADERBOARD_DURATION");
        }

        return normalizedMode switch
        {
            "daily" => daily.GetAsync(
                userId,
                period,
                limit,
                cancellationToken),

            "rush" when durationSeconds.HasValue =>
                rush.GetAsync(
                    userId,
                    durationSeconds.Value,
                    period,
                    limit,
                    cancellationToken),

            "rush" => throw new AppException(
                400, "INVALID_RUSH_DURATION"),

            _ => throw new AppException(
                400, "INVALID_LEADERBOARD_MODE")
        };
    }
}