using DailyChessPuzzleApi.DTOs.Messaging;
using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Services.Messaging;
using DailyChessPuzzleApi.Services.Social;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[Authorize]
[Route("api/messaging/conversations")]
[ServiceFilter(typeof(MessagingAvailabilityFilter))]
public sealed class ConversationsController(
    IConversationService conversations,
    ConversationListService list,
    SocialTargetResolver targets,
    ConversationMuteService mute,
    IMessageMutationService mutations,
    MessagingChangeDispatcher notifications)
    : SocialControllerBase
{
    [HttpPost("open")]
    [EnableRateLimiting("messaging-write")]
    public async Task<IActionResult> Open(
        SocialTargetRequest request,
        CancellationToken ct)
    {
        var targetId = await targets.ResolveAsync(
            request, ct);

        var result = await conversations.OpenAsync(
            CurrentUserId, targetId, ct);

        return Success(result);
    }

    [HttpGet]
    [EnableRateLimiting("messaging-read")]
    public async Task<IActionResult> List(
        CancellationToken ct,
        int page = 1,
        int pageSize = 20)
        => Success(await list.GetAsync(
            CurrentUserId, page, pageSize, ct));

    [HttpGet("{conversationId:guid}")]
    [EnableRateLimiting("messaging-read")]
    public async Task<IActionResult> Get(
        Guid conversationId,
        CancellationToken ct)
        => Success(await conversations.GetAsync(
            CurrentUserId, conversationId, ct));

    [HttpPut("{conversationId:guid}/mute")]
    [EnableRateLimiting("messaging-write")]
    public async Task<IActionResult> Mute(
        Guid conversationId,
        UpdateConversationMuteRequest request,
        CancellationToken ct)
        => Success(await mute.UpdateAsync(
            CurrentUserId, conversationId, request, ct));

    [HttpPost("{conversationId:guid}/clear")]
    [EnableRateLimiting("messaging-write")]
    public async Task<IActionResult> Clear(
        Guid conversationId,
        CancellationToken ct)
    {
        var result = await mutations.ClearConversationAsync(
            CurrentUserId, conversationId, ct);

        await notifications.NotifyUserAsync(
            CurrentUserId,
            conversationId,
            MessagingEventType.ConversationChanged,
            CancellationToken.None);

        return Success(result);
    }
}