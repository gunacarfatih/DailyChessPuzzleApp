using System.Collections.Immutable;

namespace DailyChessPuzzleApi.Models.Games;

public sealed record CachedPuzzle(
    int Id,
    string Fen,
    ImmutableArray<string> Moves,
    int Rating,
    bool IsActive);