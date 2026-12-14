using DailyChessPuzzleApi.Models.Battle;

namespace DailyChessPuzzleApi.DTOs.Battle;

public sealed record BattleChangedDto(
    Guid MatchId,
    long Version,
    BattleMatchStatus Status);