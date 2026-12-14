namespace DailyChessPuzzleApi.Services.Social;

public static class SocialHubGroups
{
    public static string User(int userId)
    {
        if (userId <= 0)
            throw new ArgumentOutOfRangeException(
                nameof(userId));

        return $"social:user:{userId}";
    }
}