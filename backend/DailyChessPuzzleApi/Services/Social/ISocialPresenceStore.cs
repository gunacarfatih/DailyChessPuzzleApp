using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.Services.Social;

public interface ISocialPresenceStore
{
    Task HeartbeatAsync(
        int userId,
        string connectionId);

    Task DisconnectAsync(
        int userId,
        string connectionId);

    Task SetInGameAsync(
        int userId,
        string connectionId,
        bool inGame);

    Task<SocialPresenceSnapshot> GetAsync(
        int userId);
}