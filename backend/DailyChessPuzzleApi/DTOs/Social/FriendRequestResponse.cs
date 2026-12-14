using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.DTOs.Social;

public sealed record FriendRequestResponse(
    Guid RequestId,
    FriendRequestStatus Status,
    DateTime CreatedAtUtc,
    DateTime ExpiresAtUtc,
    DateTime? RespondedAtUtc);