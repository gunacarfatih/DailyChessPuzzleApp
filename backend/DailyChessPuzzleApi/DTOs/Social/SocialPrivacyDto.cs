using DailyChessPuzzleApi.Models.Social;

namespace DailyChessPuzzleApi.DTOs.Social;

public sealed record SocialPrivacyDto(
    SocialAudience FriendRequests,
    SocialAudience Messages,
    SocialAudience BattleInvites,
    SocialAudience OnlineStatus,
    SocialAudience LastSeen);