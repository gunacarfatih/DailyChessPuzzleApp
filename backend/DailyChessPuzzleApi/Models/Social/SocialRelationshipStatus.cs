namespace DailyChessPuzzleApi.Models.Social;

public enum SocialRelationshipStatus
{
    None = 0,
    Friends = 1,
    OutgoingRequest = 2,
    IncomingRequest = 3,
    Blocked = 4,
    Unavailable = 5
}