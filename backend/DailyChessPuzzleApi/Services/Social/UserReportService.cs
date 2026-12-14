using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Social;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class UserReportService(
    ApplicationDbContext context,
    SocialTransactionLocks locks,
    IOptions<SocialSettings> options)
{
    public async Task<UserReportResponse> ReportAsync(
        int reporterId,
        int reportedUserId,
        UserReportReason reason,
        string? description,
        CancellationToken cancellationToken = default)
    {
        if (reporterId <= 0 ||
            reportedUserId <= 0 ||
            reporterId == reportedUserId)
        {
            throw new AppException(
                400, "INVALID_REPORT_TARGET");
        }

        if (!Enum.IsDefined(reason))
        {
            throw new AppException(
                400, "INVALID_REPORT_REASON");
        }

        description = string.IsNullOrWhiteSpace(description)
            ? null
            : description.Trim();

        if (description != null &&
            description.Length >
                options.Value.MaximumReportDescriptionLength)
        {
            throw new AppException(
                400, "REPORT_DESCRIPTION_TOO_LONG");
        }

        if (reason == UserReportReason.Other &&
            string.IsNullOrWhiteSpace(description))
        {
            throw new AppException(
                400, "REPORT_DESCRIPTION_REQUIRED");
        }

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await locks.LockUsersAsync(
            reporterId,
            reportedUserId,
            cancellationToken);

        var now = DateTime.UtcNow;

        var cooldownStart = now.AddHours(
            -options.Value.ReportCooldownHours);

        var existing = await context.UserReports
            .AsNoTracking()
            .AnyAsync(
                x => x.ReporterId == reporterId &&
                     x.ReportedUserId == reportedUserId &&
                     x.CreatedAtUtc > cooldownStart,
                cancellationToken);

        if (existing)
        {
            throw new AppException(
                429, "USER_REPORT_COOLDOWN");
        }

        var report = new UserReport
        {
            Id = Guid.NewGuid(),
            ReporterId = reporterId,
            ReportedUserId = reportedUserId,
            Reason = reason,
            Description = description,
            Status = UserReportStatus.Pending,
            CreatedAtUtc = now
        };

        context.UserReports.Add(report);

        await context.SaveChangesAsync(
            cancellationToken);

        await transaction.CommitAsync(
            cancellationToken);

        return new UserReportResponse(
            report.Id,
            report.Status,
            report.CreatedAtUtc);
    }
}