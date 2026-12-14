using System.Security.Claims;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services;
using DailyChessPuzzleApi.Services.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Hubs;

[Authorize]
public sealed class BattleHub(
    ApplicationDbContext context,
    TokenVersionValidator tokenValidator,
    IBattleSessionStore sessions,
    IBattleService battle,
    BattleConnectionCoordinator connections,
    IOptions<BattleSettings> options,
    ILogger<BattleHub> logger)
    : Hub
{
    private const string MatchKey =
        "battle:match-id";

    private const string HeartbeatKey =
        "battle:last-heartbeat";

    public override async Task OnConnectedAsync()
    {
        var userId = await GetAuthorizedUserAsync();

        if (!userId.HasValue)
            return;

        await Groups.AddToGroupAsync(
            Context.ConnectionId,
            BattleHubGroups.User(userId.Value),
            Context.ConnectionAborted);

        await base.OnConnectedAsync();
    }

    public async Task<BattleSessionResponse> JoinMatch(
        Guid matchId)
    {
        var userId = await RequireUserAsync();

        var session = await sessions.GetAsync(
            matchId,
            Context.ConnectionAborted);

        if (session is null ||
            (session.PlayerA.UserId != userId &&
             session.PlayerB.UserId != userId))
        {
            throw new HubException(
                "BATTLE_MATCH_NOT_FOUND");
        }

        if (Context.Items.TryGetValue(
                MatchKey, out var previous) &&
            previous is Guid previousMatch &&
            previousMatch != matchId)
        {
            await connections.DisconnectAsync(
                previousMatch,
                userId,
                Context.ConnectionId,
                Context.ConnectionAborted);
        }

        Context.Items[MatchKey] = matchId;

        await connections.HeartbeatAsync(
            matchId,
            userId,
            Context.ConnectionId,
            Context.ConnectionAborted);

        Context.Items[HeartbeatKey] =
            DateTime.UtcNow;

        return await battle.GetAsync(
            userId,
            matchId,
            Context.ConnectionAborted);
    }

    public async Task Heartbeat()
    {
        var userId = await RequireUserAsync();

        var matchId = RequireJoinedMatch();

        var now = DateTime.UtcNow;

        if (Context.Items.TryGetValue(
                HeartbeatKey, out var previous) &&
            previous is DateTime last &&
            now - last < TimeSpan.FromSeconds(2))
        {
            return;
        }

        await connections.HeartbeatAsync(
            matchId,
            userId,
            Context.ConnectionId,
            Context.ConnectionAborted);

        Context.Items[HeartbeatKey] = now;
    }

    public async Task<BattleSessionResponse> Ready()
    {
        var userId = await RequireUserAsync();

        var matchId = RequireJoinedMatch();

        await connections.HeartbeatAsync(
            matchId,
            userId,
            Context.ConnectionId,
            Context.ConnectionAborted);

        return await battle.ReadyAsync(
            userId,
            matchId,
            Context.ConnectionAborted);
    }

    public async Task<BattleSessionResponse> GetState()
    {
        var userId = await RequireUserAsync();

        return await battle.GetAsync(
            userId,
            RequireJoinedMatch(),
            Context.ConnectionAborted);
    }

    public override async Task OnDisconnectedAsync(
        Exception? exception)
    {
        var userId = GetUserId();

        if (userId.HasValue &&
            Context.Items.TryGetValue(
                MatchKey, out var value) &&
            value is Guid matchId)
        {
            try
            {
                using var timeout =
                    new CancellationTokenSource(
                        TimeSpan.FromSeconds(5));

                await connections.DisconnectAsync(
                    matchId,
                    userId.Value,
                    Context.ConnectionId,
                    timeout.Token);
            }
            catch (Exception cleanupException)
            {
                logger.LogWarning(
                    cleanupException,
                    "Battle disconnect cleanup failed.");
            }
        }

        await base.OnDisconnectedAsync(exception);
    }

    private Guid RequireJoinedMatch()
    {
        if (Context.Items.TryGetValue(
                MatchKey, out var value) &&
            value is Guid matchId)
        {
            return matchId;
        }

        throw new HubException(
            "BATTLE_MATCH_NOT_JOINED");
    }

    private async Task<int> RequireUserAsync()
    {
        return await GetAuthorizedUserAsync()
            ?? throw new HubException(
                "BATTLE_UNAUTHORIZED");
    }

    private async Task<int?> GetAuthorizedUserAsync()
    {
        var userId = GetUserId();

        var claim = Context.User?
            .FindFirstValue("token_version");

        if (!options.Value.Enabled ||
            !userId.HasValue ||
            !int.TryParse(claim, out var tokenVersion) ||
            tokenVersion < 0)
        {
            Context.Abort();
            return null;
        }

        var valid = await tokenValidator.IsCurrentAsync(
            context,
            userId.Value,
            tokenVersion,
            Context.ConnectionAborted);

        if (!valid)
        {
            Context.Abort();
            return null;
        }

        return userId;
    }

    private int? GetUserId()
    {
        var claim = Context.User?
            .FindFirstValue(ClaimTypes.NameIdentifier)
            ?? Context.User?.FindFirstValue("sub");

        return int.TryParse(claim, out var userId)
            && userId > 0
                ? userId
                : null;
    }
}