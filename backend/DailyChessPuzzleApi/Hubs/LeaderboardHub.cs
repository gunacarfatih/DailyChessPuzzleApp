
using Microsoft.AspNetCore.SignalR;
using DailyChessPuzzleApi.Helpers;
using DailyChessPuzzleApi.Services.Rush;

namespace DailyChessPuzzleApi.Hubs;

public class LeaderboardHub : Hub
{
    private static readonly string[] SupportedPeriods =
    {
        "daily",
        "weekly",
        "monthly",
        "alltime"
    };

    public Task JoinLeaderboard(
        string period,
        string? countryCode = null)
    {
        var normalizedPeriod = NormalizePeriod(period);
        var normalizedCountry = NormalizeCountry(countryCode);

        var tasks = new List<Task>
        {
            Groups.AddToGroupAsync(
                Context.ConnectionId,
                $"leaderboard:{normalizedPeriod}")
        };

        if (normalizedCountry != null)
        {
            tasks.Add(
                Groups.AddToGroupAsync(
                    Context.ConnectionId,
                    $"leaderboard:{normalizedPeriod}:{normalizedCountry}"));
        }

        return Task.WhenAll(tasks);
    }

    public Task LeaveLeaderboard(
        string period,
        string? countryCode = null)
    {
        var normalizedPeriod = NormalizePeriod(period);
        var normalizedCountry = NormalizeCountry(countryCode);

        var tasks = new List<Task>
        {
            Groups.RemoveFromGroupAsync(
                Context.ConnectionId,
                $"leaderboard:{normalizedPeriod}")
        };

        if (normalizedCountry != null)
        {
            tasks.Add(
                Groups.RemoveFromGroupAsync(
                    Context.ConnectionId,
                    $"leaderboard:{normalizedPeriod}:{normalizedCountry}"));
        }

        return Task.WhenAll(tasks);
    }

    public Task JoinAllLeaderboards(
        string? countryCode = null)
    {
        return Task.WhenAll(
            SupportedPeriods.Select(
                period => JoinLeaderboard(
                    period,
                    countryCode)));
    }

    public Task LeaveAllLeaderboards(
        string? countryCode = null)
    {
        return Task.WhenAll(
            SupportedPeriods.Select(
                period => LeaveLeaderboard(
                    period,
                    countryCode)));
    }

    public Task JoinRushLeaderboard(
        int durationSeconds,
        string period,
        string? countryCode = null)
    {
        ValidateRushDuration(durationSeconds);

        return Groups.AddToGroupAsync(
            Context.ConnectionId,
            RushLeaderboardGroups.Create(
                durationSeconds,
                NormalizePeriod(period),
                NormalizeCountry(countryCode)));
    }

    public Task LeaveRushLeaderboard(
        int durationSeconds,
        string period,
        string? countryCode = null)
    {
        ValidateRushDuration(durationSeconds);

        return Groups.RemoveFromGroupAsync(
            Context.ConnectionId,
            RushLeaderboardGroups.Create(
                durationSeconds,
                NormalizePeriod(period),
                NormalizeCountry(countryCode)));
    }

    private void ValidateRushDuration(int durationSeconds)
    {
        var rules = Context.GetHttpContext()?
            .RequestServices.GetRequiredService<RushRules>();

        if (rules == null ||
            !rules.IsAllowedDuration(durationSeconds))
        {
            throw new HubException("INVALID_RUSH_DURATION");
        }
    }

    private static string NormalizePeriod(string period)
    {
        var normalizedPeriod =
            period?.Trim().ToLowerInvariant();

        if (normalizedPeriod is not
            ("daily" or "weekly" or "monthly" or "alltime"))
        {
            throw new HubException(
                "INVALID_LEADERBOARD_PERIOD");
        }

        return normalizedPeriod;
    }

    private static string? NormalizeCountry(
        string? countryCode)
    {
        return CountryCodeHelper.Normalize(countryCode);
    }
}
