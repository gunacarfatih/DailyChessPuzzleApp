using System.Globalization;
using System.Text.RegularExpressions;

namespace DailyChessPuzzle.DataImporter.Import;

public static class LichessPuzzleValidator
{
    private static readonly Regex IdPattern = new(
        @"\A[A-Za-z0-9]{5}\z",
        RegexOptions.CultureInvariant);

    private static readonly Regex MovePattern = new(
        @"\A[a-h][1-8][a-h][1-8][qrbn]?\z",
        RegexOptions.CultureInvariant);

    private static readonly Regex CastlingPattern = new(
        @"\AK?Q?k?q?\z",
        RegexOptions.CultureInvariant);

    public static bool TryValidateAndNormalize(
        LichessPuzzleCsvRow row)
    {
        ArgumentNullException.ThrowIfNull(row);

        if (string.IsNullOrWhiteSpace(row.PuzzleId) ||
            !IdPattern.IsMatch(row.PuzzleId.Trim()) ||
            row.Rating <= 0 ||
            string.IsNullOrWhiteSpace(row.FEN) ||
            string.IsNullOrWhiteSpace(row.Moves))
        {
            return false;
        }

        var fen = row.FEN.Split(
            (char[]?)null,
            StringSplitOptions.RemoveEmptyEntries);

        if (!IsValidFen(fen))
            return false;

        var moves = row.Moves.Split(
            (char[]?)null,
            StringSplitOptions.RemoveEmptyEntries);

        if (moves.Length < 2 ||
            moves.Length % 2 != 0)
        {
            return false;
        }

        foreach (var move in moves)
        {
            if (!MovePattern.IsMatch(move))
                return false;

            if (move.AsSpan(0, 2)
                .SequenceEqual(move.AsSpan(2, 2)))
            {
                return false;
            }

            if (move.Length == 5)
            {
                var validPromotion =
                    (move[1] == '7' && move[3] == '8') ||
                    (move[1] == '2' && move[3] == '1');

                if (!validPromotion ||
                    Math.Abs(move[0] - move[2]) > 1)
                {
                    return false;
                }
            }
        }

        row.PuzzleId = row.PuzzleId.Trim();

        row.FEN = string.Join(" ", fen);

        row.Moves = string.Join(" ", moves);

        row.Themes = row.Themes.Trim();

        return true;
    }

    private static bool IsValidFen(string[] fields)
    {
        if (fields.Length != 6)
            return false;

        var ranks = fields[0].Split('/');

        if (ranks.Length != 8)
            return false;

        var whiteKings = 0;
        var blackKings = 0;
        var whitePawns = 0;
        var blackPawns = 0;
        var whitePieces = 0;
        var blackPieces = 0;

        for (var rank = 0; rank < 8; rank++)
        {
            var squares = 0;
            var previousWasDigit = false;

            foreach (var piece in ranks[rank])
            {
                if (piece is >= '1' and <= '8')
                {
                    if (previousWasDigit)
                        return false;

                    squares += piece - '0';
                    previousWasDigit = true;
                }
                else
                {
                    if (!"PNBRQKpnbrqk".Contains(piece))
                        return false;

                    previousWasDigit = false;
                    squares++;

                    if (char.IsUpper(piece))
                        whitePieces++;
                    else
                        blackPieces++;

                    switch (piece)
                    {
                        case 'K':
                            whiteKings++;
                            break;

                        case 'k':
                            blackKings++;
                            break;

                        case 'P':
                            whitePawns++;
                            if (rank is 0 or 7)
                                return false;
                            break;

                        case 'p':
                            blackPawns++;
                            if (rank is 0 or 7)
                                return false;
                            break;
                    }
                }

                if (squares > 8)
                    return false;
            }

            if (squares != 8)
                return false;
        }

        if (whiteKings != 1 ||
            blackKings != 1 ||
            whitePawns > 8 ||
            blackPawns > 8 ||
            whitePieces > 16 ||
            blackPieces > 16)
        {
            return false;
        }

        if (fields[1] != "w" &&
            fields[1] != "b")
        {
            return false;
        }

        if (fields[2] != "-" &&
            !CastlingPattern.IsMatch(fields[2]))
        {
            return false;
        }

        var enPassant = fields[3];

        if (enPassant != "-")
        {
            if (enPassant.Length != 2 ||
                enPassant[0] is < 'a' or > 'h')
            {
                return false;
            }

            var expectedRank =
                fields[1] == "w" ? '6' : '3';

            if (enPassant[1] != expectedRank)
                return false;
        }

        if (!int.TryParse(
                fields[4],
                NumberStyles.None,
                CultureInfo.InvariantCulture,
                out var halfMove) ||
            halfMove < 0)
        {
            return false;
        }

        if (!int.TryParse(
                fields[5],
                NumberStyles.None,
                CultureInfo.InvariantCulture,
                out var fullMove) ||
            fullMove < 1)
        {
            return false;
        }

        return true;
    }
}
