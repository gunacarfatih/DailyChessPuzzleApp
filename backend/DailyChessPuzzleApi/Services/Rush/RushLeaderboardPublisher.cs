using DailyChessPuzzleApi.Hubs;
using DailyChessPuzzleApi.Models.Rush;
using Microsoft.AspNetCore.SignalR;

namespace DailyChessPuzzleApi.Services.Rush;

public sealed class RushLeaderboardPublisher(
    IHubContext<LeaderboardHub> hubContext)
{
    private static readonly string[] Periods =
    [
        "daily",
        "weekly",
        "monthly",
        "alltime"
    ];

    public async Task PublishAsync(
        RushSession session,
        CancellationToken cancellationToken = default)
    {
        if (!session.UserId.HasValue ||
            session.Status == RushSessionStatus.Active)
        {
            return;
        }

        await PublishChangeAsync(
            session.DurationSeconds,
            session.CountryCode,
            DateOnly.FromDateTime(session.StartedAtUtc),
            cancellationToken);
    }

    public async Task PublishChangeAsync(
        int durationSeconds,
        string? countryCode,
        DateOnly playedOn,
        CancellationToken cancellationToken = default)
    {
        var today =
            DateOnly.FromDateTime(DateTime.UtcNow);

        foreach (var period in Periods)
        {
            var start =
                RushLeaderboardPeriods.GetStartDate(
                    period, today);

            if (playedOn > today ||
                (start.HasValue && playedOn < start.Value))
            {
                continue;
            }

            await PublishGroupAsync(
                durationSeconds,
                period,
                null,
                cancellationToken);

            if (!string.IsNullOrWhiteSpace(countryCode))
            {
                await PublishGroupAsync(
                    durationSeconds,
                    period,
                    countryCode,
                    cancellationToken);
            }
        }
    }

    private Task PublishGroupAsync(
        int durationSeconds,
        string period,
        string? countryCode,
        CancellationToken cancellationToken)
    {
        var group = RushLeaderboardGroups.Create(
            durationSeconds,
            period,
            countryCode);

        return hubContext.Clients
            .Group(group)
            .SendAsync(
                "RushLeaderboardUpdated",
                new
                {
                    durationSeconds,
                    period,
                    countryCode
                },
                cancellationToken);
    }
}