using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.Services.Battle;

public static class BattleMatchTypeRules
{
    public static bool IsRated(BattleMatchType type)
        => type is BattleMatchType.Ranked
            or BattleMatchType.RankedFriendly;

    public static bool IsFriendly(BattleMatchType type)
        => type is BattleMatchType.Friendly
            or BattleMatchType.RankedFriendly;

    public static bool IsValidInvitationType(
        BattleMatchType type)
        => IsFriendly(type);
}