namespace DailyChessPuzzleApi.Services;

public static class PuzzleDifficulty
{
    private enum Band { Easy, Medium, Hard }

    private static Band BandFor(int rating) => rating switch
    {
        <= 1000 => Band.Easy,
        <= 2000 => Band.Medium,
        _ => Band.Hard
    };

    public static string NameFor(int rating) => BandFor(rating) switch
    {
        Band.Easy => "Kolay",
        Band.Medium => "Orta",
        _ => "Zor"
    };

    public static int XpBonusFor(int rating) => BandFor(rating) switch
    {
        Band.Easy => 0,
        Band.Medium => 25,
        _ => 50
    };
}
