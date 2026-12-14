using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Services.Messaging;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[Route("api/messaging/conversations/{conversationId:guid}/messages")]
[ServiceFilter(typeof(MessagingAvailabilityFilter))]
public sealed class MessagesController(
    IMessageService messages,
    IMessageMutationService mutations,
    MessageSyncService sync,
    MessageReportService reports,
    MessagingChangeDispatcher notifications)
    : SocialControllerBase
{
    [HttpPost]
    [EnableRateLimiting("messaging-send")]
    public async Task<IActionResult> Send(
        Guid conversationId,
        SendMessageRequest request,
        CancellationToken ct)
    {
        var result = await messages.SendAsync(
            CurrentUserId, conversationId, request, ct);

        await notifications.NotifyConversationAsync(
            conversationId,
            MessagingEventType.MessageCreated,
            CancellationToken.None);

        return Success(result);
    }

    [HttpGet]
    [EnableRateLimiting("messaging-read")]
    public async Task<IActionResult> History(
        Guid conversationId,
        CancellationToken ct,
        long? beforeSequence = null,
        int pageSize = 50)
        => Success(await messages.GetHistoryAsync(
            CurrentUserId,
            conversationId,
            beforeSequence,
            pageSize,
            ct));

    [HttpGet("sync")]
    [EnableRateLimiting("messaging-read")]
    public async Task<IActionResult> Sync(
        Guid conversationId,
        CancellationToken ct,
        long afterSequence = 0,
        int pageSize = 50)
        => Success(await sync.GetAsync(
            CurrentUserId,
            conversationId,
            afterSequence,
            pageSize,
            ct));

    [HttpPut("{messageId:guid}")]
    [EnableRateLimiting("messaging-write")]
    public async Task<IActionResult> Edit(
        Guid conversationId,
        Guid messageId,
        EditMessageRequest request,
        CancellationToken ct)
    {
        var result = await mutations.EditAsync(
            CurrentUserId,
            conversationId,
            messageId,
            request,
            ct);

        await notifications.NotifyConversationAsync(
            conversationId,
            MessagingEventType.MessageEdited,
            CancellationToken.None);

        return Success(result);
    }

    [HttpPost("{messageId:guid}/delete-for-everyone")]
    [EnableRateLimiting("messaging-write")]
    public async Task<IActionResult> DeleteForEveryone(
        Guid conversationId,
        Guid messageId,
        DeleteMessageRequest request,
        CancellationToken ct)
    {
        var result = await mutations.DeleteForEveryoneAsync(
            CurrentUserId,
            conversationId,
            messageId,
            request,
            ct);

        await notifications.NotifyConversationAsync(
            conversationId,
            MessagingEventType.MessageDeleted,
            CancellationToken.None);

        return Success(result);
    }

    [HttpDelete("{messageId:guid}/self")]
    [EnableRateLimiting("messaging-write")]
    public async Task<IActionResult> DeleteForSelf(
        Guid conversationId,
        Guid messageId,
        CancellationToken ct)
    {
        var result = await mutations.DeleteForSelfAsync(
            CurrentUserId,
            conversationId,
            messageId,
            ct);

        await notifications.NotifyUserAsync(
            CurrentUserId,
            conversationId,
            MessagingEventType.MessageDeleted,
            CancellationToken.None);

        return Success(result);
    }

    [HttpPost("{messageId:guid}/report")]
    [EnableRateLimiting("messaging-report")]
    public async Task<IActionResult> Report(
        Guid conversationId,
        Guid messageId,
        ReportMessageRequest request,
        CancellationToken ct)
        => Success(await reports.ReportAsync(
            CurrentUserId,
            conversationId,
            messageId,
            request,
            ct));
}