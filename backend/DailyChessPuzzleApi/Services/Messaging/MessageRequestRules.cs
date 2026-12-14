using DailyChessPuzzleApi.Models.Messaging;

namespace DailyChessPuzzleApi.Services.Messaging;

public static class MessageRequestRules
{
    public static bool CanRespond(
        MessageRequest request,
        int userId,
        MessageRequestStatus targetStatus)
    {
        if (userId <= 0)
            return false;

        return targetStatus switch
        {
            MessageRequestStatus.Accepted =>
                request.RecipientId == userId,

            MessageRequestStatus.Rejected =>
                request.RecipientId == userId,

            MessageRequestStatus.Cancelled =>
                request.SenderId == userId,

            _ => false
        };
    }

    public static bool CanRetry(
        MessageRequest request,
        DateTime nowUtc,
        int cooldownDays)
    {
        if (request.Status != MessageRequestStatus.Rejected &&
            request.Status != MessageRequestStatus.Cancelled)
        {
            return false;
        }

        return request.RespondedAtUtc.HasValue &&
            nowUtc >= request.RespondedAtUtc.Value
                .AddDays(cooldownDays);
    }
}