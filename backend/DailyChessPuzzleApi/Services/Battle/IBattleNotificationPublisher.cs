using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public interface IBattleNotificationPublisher
{
    Task PublishAsync(
        BattleSession session,
        CancellationToken cancellationToken = default);
}