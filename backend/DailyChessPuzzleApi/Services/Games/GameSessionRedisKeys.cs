
using System.Globalization;
using DailyChessPuzzleApi.Models.Games;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Games;

public static class GameSessionRedisKeys
{
    public static RedisKey Session(
        string prefix,
        GameSessionType type,
        int sessionId)
    {
        ValidatePrefix(prefix);

        if (sessionId <= 0)
        {
            throw new ArgumentOutOfRangeException(
                nameof(sessionId));
        }

        string gameType = type switch
        {
            GameSessionType.Daily => "daily",
            GameSessionType.Bonus => "bonus",

            _ => throw new ArgumentOutOfRangeException(
                nameof(type))
        };

        string id = sessionId.ToString(
            CultureInfo.InvariantCulture);

        return $"{prefix}:{{{gameType}:{id}}}";
    }

    public static RedisKey Operations(
        string prefix,
        GameSessionType type,
        int sessionId)
    {
        RedisKey sessionKey = Session(
            prefix,
            type,
            sessionId);

        return $"{sessionKey}:operations";
    }

    public static RedisKey Unfinalized(string prefix, GameSessionType type, int sessionId) =>
        $"{Session(prefix, type, sessionId)}:unfinalized";

    public static RedisValue UnfinalizedPattern(string prefix)
    {
        ValidatePrefix(prefix);
        string escapedPrefix = prefix.Replace(@"\", @"\\").Replace("*", @"\*")
            .Replace("?", @"\?").Replace("[", @"\[").Replace("]", @"\]");
        return $"{escapedPrefix}:{{*}}:unfinalized";
    }

    public static RedisKey BonusLookup(
        string prefix,
        int userId,
        DateOnly puzzleDate)
    {
        ValidatePrefix(prefix);

        if (userId <= 0)
        {
            throw new ArgumentOutOfRangeException(
                nameof(userId));
        }

        string id = userId.ToString(
            CultureInfo.InvariantCulture);

        string date = puzzleDate.ToString(
            "yyyyMMdd",
            CultureInfo.InvariantCulture);

        return $"{prefix}:bonus:lookup:{id}:{date}";
    }

    private static void ValidatePrefix(string prefix)
    {
        if (string.IsNullOrWhiteSpace(prefix) ||
            prefix.Contains('{') ||
            prefix.Contains('}'))
        {
            throw new ArgumentException(
                "Invalid game session key prefix.",
                nameof(prefix));
        }
    }
}
