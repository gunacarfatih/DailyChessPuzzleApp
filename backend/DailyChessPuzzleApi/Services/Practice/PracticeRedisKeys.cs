using System.Security.Cryptography;
using System.Text;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services.Practice;

public static class PracticeRedisKeys
{
    public static RedisKey Session(string prefix, Guid id)
        => $"{prefix}:practice:{{practice}}:{id:N}:session";

    public static RedisKey Operation(
        string prefix,
        Guid sessionId,
        Guid operationId)
        => $"{prefix}:practice:{{practice}}:{sessionId:N}:op:{operationId:N}";

    public static RedisKey Owner(
        string prefix,
        int? userId,
        string? clientId)
    {
        if (!userId.HasValue &&
            string.IsNullOrWhiteSpace(clientId))
        {
            throw new ArgumentException("Missing session owner.");
        }

        var identity = userId.HasValue
            ? $"user:{userId.Value}"
            : $"guest:{clientId}";

        var hash = Convert.ToHexString(
            SHA256.HashData(
                Encoding.UTF8.GetBytes(identity)));

        return $"{prefix}:practice:{{practice}}:owner:{hash}";
    }
}