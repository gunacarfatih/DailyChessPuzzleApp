using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class MessageReportService(
    ApplicationDbContext context,
    ConversationQueries conversations,
    MessageQueries messages,
    IOptions<MessagingSettings> options)
{
    public async Task<MessageReportResponse> ReportAsync(
        int userId,
        Guid conversationId,
        Guid messageId,
        ReportMessageRequest request,
        CancellationToken cancellationToken = default)
    {
        if (!Enum.IsDefined(request.Reason))
        {
            throw new AppException(
                400, "INVALID_MESSAGE_REPORT_REASON");
        }

        var description = request.Description?.Trim();

        if (description?.Length >
            options.Value.MaximumReportDescriptionLength)
        {
            throw new AppException(
                400, "MESSAGE_REPORT_DESCRIPTION_TOO_LONG");
        }

        if (request.Reason == MessageReportReason.Other &&
            string.IsNullOrWhiteSpace(description))
        {
            throw new AppException(
                400, "MESSAGE_REPORT_DESCRIPTION_REQUIRED");
        }

        await using var transaction =
            await context.Database.BeginTransactionAsync(
                cancellationToken);

        await conversations.LockOwnedAsync(
            conversationId,
            userId,
            cancellationToken);

        var message = await messages.LockAsync(
            conversationId,
            messageId,
            cancellationToken);

        var member = await messages.LockMemberAsync(
            conversationId,
            userId,
            cancellationToken);

        if (message.SenderId == userId ||
            message.Type != MessageType.Text)
        {
            throw new AppException(
                400, "MESSAGE_REPORT_NOT_ALLOWED");
        }

        var existing = await context.MessageReports
            .AsNoTracking()
            .SingleOrDefaultAsync(
                x => x.MessageId == messageId &&
                     x.ReporterId == userId,
                cancellationToken);

        if (existing is not null)
        {
            await transaction.CommitAsync(
                cancellationToken);

            return Map(existing);
        }

        var hidden = message.Sequence <=
            member.HiddenThroughSequence ||
            await context.MessageDeletions.AnyAsync(
                x => x.MessageId == messageId &&
                     x.UserId == userId,
                cancellationToken);

        if (hidden)
        {
            throw new AppException(
                404, "MESSAGE_NOT_FOUND");
        }

        var report = new MessageReport
        {
            Id = Guid.NewGuid(),
            MessageId = messageId,
            ReporterId = userId,
            ReportedUserId = message.SenderId,
            Reason = request.Reason,
            Description = description,
            Status = MessageReportStatus.Pending,
            CreatedAtUtc = DateTime.UtcNow
        };

        context.MessageReports.Add(report);

        await context.SaveChangesAsync(
            cancellationToken);

        await transaction.CommitAsync(
            cancellationToken);

        return Map(report);
    }

    private static MessageReportResponse Map(
        MessageReport report)
        => new(
            report.Id,
            report.Status,
            report.CreatedAtUtc);
}