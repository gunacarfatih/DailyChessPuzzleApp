namespace DailyChessPuzzleApi.Services.Battle;

public static class BattleRedisKeys
{
    private static string Root(string prefix)
        => $"{prefix}:battle:{{battle}}";

    public static string Session(
        string prefix,
        Guid matchId)
        => $"{Root(prefix)}:{matchId:N}:session";

    public static string Operations(
        string prefix,
        Guid matchId)
        => $"{Root(prefix)}:{matchId:N}:operations";

    public static string Player(
        string prefix,
        int userId)
        => $"{Root(prefix)}:player:{userId}";

    public static string Recoverable(string prefix)
        => $"{Root(prefix)}:recoverable";

    public static string Queue(
        string prefix,
        int durationSeconds)
        => $"{Root(prefix)}:queue:{durationSeconds}";

    public static string QueueTicket(
        string prefix,
        int userId)
        => $"{Root(prefix)}:ticket:{userId}";
}