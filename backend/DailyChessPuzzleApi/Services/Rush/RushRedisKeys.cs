using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Rush;

public static class RushRedisKeys
{
    public static RedisKey Session(string prefix, Guid id)
    {
        if (id == Guid.Empty)
            throw new ArgumentException("Invalid session ID.");

        return $"{prefix}:rush:{{rush}}:{id:N}:session";
    }

    public static RedisKey Operations(string prefix, Guid id)
        => $"{prefix}:rush:{{rush}}:{id:N}:operations";

    public static RedisKey Owner(
        string prefix,
        int? userId,
        string? clientId)
    {
        string identity = userId.HasValue
            ? $"user:{userId.Value}"
            : $"guest:{clientId}";

        string hash = Convert.ToHexString(
            System.Security.Cryptography.SHA256.HashData(
                System.Text.Encoding.UTF8.GetBytes(identity)));

        return $"{prefix}:rush:{{rush}}:owner:{hash}";
    }

    public static RedisValue SessionPattern(string prefix)
    {
        string escaped = prefix
            .Replace(@"\", @"\\")
            .Replace("*", @"\*")
            .Replace("?", @"\?")
            .Replace("[", @"\[")
            .Replace("]", @"\]");

        return $"{escaped}:rush:*:session";
    }
}