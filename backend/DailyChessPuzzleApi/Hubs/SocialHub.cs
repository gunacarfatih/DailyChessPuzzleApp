using DailyChessPuzzleApi.Services;
using System.Security.Claims;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Services.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Hubs;

[Authorize]
public sealed class SocialHub(
    ApplicationDbContext context,
    TokenVersionValidator tokenValidator,
    ISocialPresenceStore presence,
    IOptions<SocialSettings> options,
    ILogger<SocialHub> logger)
    : Hub
{
    private const string HeartbeatKey =
        "social:last-heartbeat";

    public override async Task OnConnectedAsync()
    {
        if (!options.Value.Enabled)
        {
            Context.Abort();
            return;
        }

        var userId = GetUserId();

        if (!userId.HasValue ||
            !await IsValidUserAsync(userId.Value))
        {
            Context.Abort();
            return;
        }

        await Groups.AddToGroupAsync(
            Context.ConnectionId,
            SocialHubGroups.User(userId.Value),
            Context.ConnectionAborted);

        try
        {
            await presence.HeartbeatAsync(
                userId.Value,
                Context.ConnectionId);

            Context.Items[HeartbeatKey] =
                DateTime.UtcNow;
        }
        catch (RedisException exception)
        {
            logger.LogWarning(
                exception,
                "Unable to register social presence.");
        }

        await base.OnConnectedAsync();
    }

    public async Task Heartbeat()
    {
        if (!options.Value.Enabled)
        {
            Context.Abort();
            return;
        }

        var userId = GetUserId();

        if (!userId.HasValue)
        {
            Context.Abort();
            return;
        }

        var now = DateTime.UtcNow;

        if (Context.Items.TryGetValue(
                HeartbeatKey, out var previous) &&
            previous is DateTime lastHeartbeat &&
            now - lastHeartbeat < TimeSpan.FromSeconds(
                Math.Max(
                    1,
                    options.Value.PresenceHeartbeatSeconds / 2)))
        {
            return;
        }

        if (!await IsValidUserAsync(userId.Value))
        {
            Context.Abort();
            return;
        }

        Context.Items[HeartbeatKey] = now;

        try
        {
            await presence.HeartbeatAsync(
                userId.Value,
                Context.ConnectionId);
        }
        catch (RedisException exception)
        {
            logger.LogWarning(
                exception,
                "Social heartbeat failed.");
        }
    }

    public override async Task OnDisconnectedAsync(
        Exception? exception)
    {
        var userId = GetUserId();

        if (userId.HasValue)
        {
            try
            {
                await presence.DisconnectAsync(
                    userId.Value,
                    Context.ConnectionId);
            }
            catch (RedisException redisException)
            {
                logger.LogWarning(
                    redisException,
                    "Social presence cleanup failed.");
            }
        }

        await base.OnDisconnectedAsync(exception);
    }

    private async Task<bool> IsValidUserAsync(int userId)
    {
        var claim = Context.User?
            .FindFirstValue("token_version");

        if (!int.TryParse(claim, out var tokenVersion) ||
            tokenVersion < 0)
        {
            return false;
        }

        return await tokenValidator.IsCurrentAsync(
            context,
            userId,
            tokenVersion,
            Context.ConnectionAborted);
    }

    private int? GetUserId()
    {
        var value = Context.User?.FindFirstValue(
            ClaimTypes.NameIdentifier)
            ?? Context.User?.FindFirstValue("sub");

        return int.TryParse(value, out var userId)
            && userId > 0
                ? userId
                : null;
    }
}