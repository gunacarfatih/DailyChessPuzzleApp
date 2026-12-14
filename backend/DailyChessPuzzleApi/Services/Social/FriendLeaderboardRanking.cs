using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class FriendLeaderboardRanking(
    SocialUserMapper mapper)
{
    public static void ValidateLimit(int limit)
    {
        if (limit is < 1 or > 100)
        {
            throw new AppException(
                400, "INVALID_LIMIT");
        }
    }

    public FriendLeaderboardResponse Create(
        string mode,
        string period,
        int? durationSeconds,
        int currentUserId,
        int limit,
        IEnumerable<FriendLeaderboardScore> scores)
    {
        ValidateLimit(limit);

        var ordered = scores
            .OrderByDescending(x => x.Score)
            .ThenBy(x => x.UserId)
            .ToArray();

        var entries = new List<FriendLeaderboardEntry>();

        FriendLeaderboardEntry? currentUser = null;

        decimal? previousScore = null;
        int rank = 0;

        for (int i = 0; i < ordered.Length; i++)
        {
            var score = ordered[i];

            if (previousScore != score.Score)
                rank = i + 1;

            var entry = new FriendLeaderboardEntry(
                rank,
                mapper.Map(
                    score.UserId,
                    score.Username,
                    score.CountryCode),
                score.Score,
                score.SolvedCount,
                score.UserId == currentUserId);

            if (entry.IsCurrentUser)
                currentUser = entry;

            if (i < limit)
                entries.Add(entry);

            previousScore = score.Score;
        }

        return new FriendLeaderboardResponse(
            mode,
            period,
            durationSeconds,
            ordered.Length,
            entries,
            currentUser);
    }
}