namespace DailyChessPuzzleApi.Services.Battle;

public static class BattleHubGroups
{
    public static string User(int userId)
        => $"battle:user:{userId}";

    public static string Match(Guid matchId)
        => $"battle:match:{matchId:N}";
}