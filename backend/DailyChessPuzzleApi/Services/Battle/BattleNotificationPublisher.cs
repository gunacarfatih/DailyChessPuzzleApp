using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Hubs;
using DailyChessPuzzleApi.Models.Battle;
using Microsoft.AspNetCore.SignalR;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleNotificationPublisher(
    IHubContext<BattleHub> hub,
    ILogger<BattleNotificationPublisher> logger)
    : IBattleNotificationPublisher
{
    public async Task PublishAsync(
        BattleSession session,
        CancellationToken cancellationToken = default)
    {
        var payload = new BattleChangedDto(
            session.Id,
            session.Version,
            session.Status);

        try
        {
            await hub.Clients.Groups(
                BattleHubGroups.User(
                    session.PlayerA.UserId),
                BattleHubGroups.User(
                    session.PlayerB.UserId))
                .SendAsync(
                    "BattleChanged",
                    payload,
                    cancellationToken);
        }
        catch (Exception exception)
        {
            logger.LogWarning(
                exception,
                "Battle notification failed. Match: {MatchId}",
                session.Id);
        }
    }
}