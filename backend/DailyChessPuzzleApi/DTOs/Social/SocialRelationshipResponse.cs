using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.DTOs.Social;

public sealed record SocialRelationshipResponse(
    SocialRelationshipStatus Status,
    Guid? PendingRequestId,
    DateTime? FriendsSinceUtc,
    bool CanSendFriendRequest,
    bool CanSendMessageRequest,
    bool CanSendBattleInvite);