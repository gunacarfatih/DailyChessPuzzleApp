namespace DailyChessPuzzleApi.Models.Social;

public sealed class SocialPrivacySettings
{
    public int UserId { get; set; }

    public SocialAudience FriendRequests { get; set; }
        = SocialAudience.Everyone;

    public SocialAudience Messages { get; set; }
        = SocialAudience.Everyone;

    public SocialAudience BattleInvites { get; set; }
        = SocialAudience.FriendsOnly;

    public SocialAudience OnlineStatus { get; set; }
        = SocialAudience.FriendsOnly;

    public SocialAudience LastSeen { get; set; }
        = SocialAudience.FriendsOnly;

    public DateTime UpdatedAtUtc { get; set; }
}