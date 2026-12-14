using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Social;
using DailyChessPuzzleApi.Services.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class SocialReportPostgresIntegrationTests
{
    private static UserReportService Service(
        ApplicationDbContext context)
    {
        return new UserReportService(
            context,
            new SocialTransactionLocks(context),
            Options.Create(new SocialSettings()));
    }

    private static async Task<int[]> SeedAsync(
        ApplicationDbContext context)
    {
        var users = Enumerable.Range(1, 3)
            .Select(index => new User
            {
                Username = $"report-test-{index}",
                FirstName = "Report",
                LastName = "Test",
                Email = $"report-{index}@example.test",
                EmailVerified = true,
                CreatedAtUtc = DateTime.UtcNow
            })
            .ToArray();

        context.Users.AddRange(users);
        await context.SaveChangesAsync();

        return users.Select(x => x.Id).ToArray();
    }

    [PostgresFact]
    public async Task Report_is_persisted_as_pending()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var result = await Service(context).ReportAsync(
            users[0],
            users[1],
            UserReportReason.Spam,
            "  Repeated spam  ");

        Assert.Equal(
            UserReportStatus.Pending,
            result.Status);

        var report = await context.UserReports
            .AsNoTracking()
            .SingleAsync();

        Assert.Equal(users[0], report.ReporterId);
        Assert.Equal(users[1], report.ReportedUserId);
        Assert.Equal("Repeated spam", report.Description);
    }

    [PostgresFact]
    public async Task Self_reporting_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        await Assert.ThrowsAsync<AppException>(
            () => Service(context).ReportAsync(
                users[0],
                users[0],
                UserReportReason.Spam,
                null));

        Assert.False(
            await context.UserReports.AnyAsync());
    }

    [PostgresFact]
    public async Task Repeated_report_enforces_cooldown()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        await Service(context).ReportAsync(
            users[0], users[1],
            UserReportReason.Spam, null);

        var exception =
            await Assert.ThrowsAsync<AppException>(
                () => Service(context).ReportAsync(
                    users[0], users[1],
                    UserReportReason.Harassment, null));

        Assert.Equal(
            "USER_REPORT_COOLDOWN",
            exception.ErrorCode);

        Assert.Equal(
            1,
            await context.UserReports.CountAsync());
    }

    [PostgresFact]
    public async Task Different_reporters_can_report_same_user()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        await Service(context).ReportAsync(
            users[0], users[1],
            UserReportReason.Spam, null);

        await Service(context).ReportAsync(
            users[2], users[1],
            UserReportReason.Spam, null);

        Assert.Equal(
            2,
            await context.UserReports.CountAsync());
    }

    [PostgresFact]
    public async Task Other_reason_requires_description()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var exception =
            await Assert.ThrowsAsync<AppException>(
                () => Service(context).ReportAsync(
                    users[0], users[1],
                    UserReportReason.Other, " "));

        Assert.Equal(
            "REPORT_DESCRIPTION_REQUIRED",
            exception.ErrorCode);
    }

    [PostgresFact]
    public async Task Invalid_report_reason_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var exception =
            await Assert.ThrowsAsync<AppException>(
                () => Service(context).ReportAsync(
                    users[0], users[1],
                    (UserReportReason)999, null));

        Assert.Equal(
            "INVALID_REPORT_REASON",
            exception.ErrorCode);
    }

    [PostgresFact]
    public async Task Oversized_description_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var exception =
            await Assert.ThrowsAsync<AppException>(
                () => Service(context).ReportAsync(
                    users[0], users[1],
                    UserReportReason.Spam,
                    new string('x', 1001)));

        Assert.Equal(
            "REPORT_DESCRIPTION_TOO_LONG",
            exception.ErrorCode);
    }

    [PostgresFact]
    public async Task Reporting_is_allowed_after_blocking()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        await using var context = database.CreateContext();
        var users = await SeedAsync(context);

        var friendships = new FriendshipService(
            context,
            new SocialTransactionLocks(context),
            new SocialRelationshipQueries(context));

        await friendships.BlockAsync(
            users[0], users[1]);

        await Service(context).ReportAsync(
            users[0], users[1],
            UserReportReason.Harassment, null);

        Assert.Equal(
            1,
            await context.UserReports.CountAsync());
    }
}