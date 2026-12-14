namespace DailyChessPuzzleApi.Services.Practice;

public static class PracticeThemeCatalog
{
    private static readonly string[] Themes =
    [
        "endgame", "short", "middlegame", "crushing",
        "mate", "advantage", "long", "oneMove",
        "mateIn1", "mateIn2", "master", "fork",
        "kingsideAttack", "veryLong", "sacrifice",
        "advancedPawn", "defensiveMove", "rookEndgame",
        "pin", "discoveredAttack", "opening",
        "quietMove", "deflection", "hangingPiece",
        "backRankMate", "pawnEndgame", "mateIn3",
        "attraction", "exposedKing", "promotion",
        "skewer", "discoveredCheck", "queensideAttack",
        "clearance", "bishopEndgame", "queenEndgame",
        "pillsburysMate", "intermezzo", "masterVsMaster",
        "zugzwang", "operaMate", "queenRookEndgame",
        "knightEndgame", "trappedPiece", "attackingF2F7",
        "doubleCheck", "capturingDefender", "smotheredMate",
        "epauletteMate", "interference", "mateIn4",
        "equality", "xRayAttack", "cornerMate",
        "hookMate", "enPassant", "morphysMate",
        "collinearMove", "arabianMate", "anastasiaMate",
        "swallowstailMate", "dovetailMate", "triangleMate",
        "doubleBishopMate", "blindSwineMate", "killBoxMate",
        "bodenMate", "vukovicMate", "balestraMate",
        "castling", "mateIn5", "superGM", "underPromotion"
    ];

    private static readonly Dictionary<string, string> Lookup =
        Themes.ToDictionary(
            x => x,
            x => x,
            StringComparer.OrdinalIgnoreCase);

    public static IReadOnlyList<string> GetAll()
    {
        return Array.AsReadOnly(Themes);
    }

    public static bool TryNormalize(
        string? value,
        out string normalized)
    {
        normalized = string.Empty;

        if (string.IsNullOrWhiteSpace(value))
            return false;

        if (!Lookup.TryGetValue(value.Trim(), out var theme))
            return false;

        normalized = theme;

        return true;
    }

    public static IReadOnlyList<string> Normalize(
        IEnumerable<string>? values,
        int maximumSelectedThemes = 10)
    {
        var result = new HashSet<string>(
            StringComparer.Ordinal);

        foreach (var value in values ?? [])
        {
            if (!TryNormalize(value, out var normalized))
                throw new ArgumentException("Invalid practice theme.");

            result.Add(normalized);

            if (result.Count > maximumSelectedThemes)
                throw new ArgumentException("Too many practice themes.");
        }

        return result.OrderBy(x => x, StringComparer.Ordinal)
            .ToArray();
    }
}