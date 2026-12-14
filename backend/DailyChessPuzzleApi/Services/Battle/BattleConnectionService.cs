using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleConnectionService(
    BattleGameEngine engine,
    IOptions<BattleSettings> options)
{
    public bool Disconnect(
        BattleSession session,
        int userId,
        DateTime nowUtc)
    {
        if (session.Status != BattleMatchStatus.Active)
            return false;

        var player = engine.GetPlayer(session, userId);

        if (!player.IsConnected)
            return false;

        player.IsConnected = false;
        player.DisconnectedAtUtc = nowUtc;

        player.ReconnectDeadlineUtc = nowUtc.AddSeconds(
            options.Value.ReconnectGraceSeconds);

        return true;
    }

    public bool Reconnect(
        BattleSession session,
        int userId,
        DateTime nowUtc)
    {
        if (session.Status != BattleMatchStatus.Active ||
            session.DeadlineUtc is null ||
            nowUtc >= session.DeadlineUtc.Value)
        {
            return false;
        }

        var player = engine.GetPlayer(session, userId);

        if (player.IsForfeited ||
            player.IsConnected ||
            player.ReconnectDeadlineUtc is null ||
            nowUtc >= player.ReconnectDeadlineUtc.Value)
        {
            return false;
        }

        player.IsConnected = true;
        player.DisconnectedAtUtc = null;
        player.ReconnectDeadlineUtc = null;

        return true;
    }
}