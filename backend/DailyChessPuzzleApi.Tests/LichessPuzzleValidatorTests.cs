extern alias importer;

using Xunit;
using Validator = importer::DailyChessPuzzle.DataImporter.Import.LichessPuzzleValidator;
using CsvRow = importer::DailyChessPuzzle.DataImporter.Import.LichessPuzzleCsvRow;

namespace DailyChessPuzzleApi.Tests;

public sealed class LichessPuzzleValidatorTests
{
    private const string Fen =
        "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1";

    [Theory]
    [InlineData(399)]
    [InlineData(799)]
    [InlineData(1200)]
    [InlineData(3200)]
    public void Positive_ratings_are_accepted(int rating)
    {
        var row = ValidRow();
        row.Rating = rating;

        Assert.True(
            Validator.TryValidateAndNormalize(row));
    }

    [Theory]
    [InlineData(0)]
    [InlineData(-1)]
    public void Non_positive_ratings_are_rejected(int rating)
    {
        var row = ValidRow();
        row.Rating = rating;

        Assert.False(
            Validator.TryValidateAndNormalize(row));
    }

    [Theory]
    [InlineData("")]
    [InlineData("abc")]
    [InlineData("abcdef")]
    [InlineData("A_123")]
    public void Invalid_lichess_ids_are_rejected(string id)
    {
        var row = ValidRow();
        row.PuzzleId = id;

        Assert.False(
            Validator.TryValidateAndNormalize(row));
    }

    [Theory]
    [InlineData("invalid")]
    [InlineData("8/8/8/8/8/8/8/8 w - - 0 1")]
    [InlineData("8/8/8/8/8/8/8/K6k x - - 0 1")]
    [InlineData("8/8/8/8/8/8/8/K6k w - - 0 0")]
    [InlineData("8/8/8/8/8/8/8/K6k w - a3 0 1")]
    [InlineData("8/8/8/8/8/8/8/PK5k w - - 0 1")]
    public void Invalid_fen_is_rejected(string fen)
    {
        var row = ValidRow();
        row.FEN = fen;

        Assert.False(
            Validator.TryValidateAndNormalize(row));
    }

    [Theory]
    [InlineData("")]
    [InlineData("e2e4")]
    [InlineData("e2e4 e7e5 g1f3")]
    [InlineData("e9e4 e7e5")]
    [InlineData("e2e2 e7e5")]
    [InlineData("e2e4q e7e5")]
    [InlineData("e7e8k e2e1q")]
    public void Invalid_move_sequences_are_rejected(string moves)
    {
        var row = ValidRow();
        row.Moves = moves;

        Assert.False(
            Validator.TryValidateAndNormalize(row));
    }

    [Fact]
    public void Whitespace_is_normalized()
    {
        var row = ValidRow();

        row.PuzzleId = "  Ab123  ";
        row.FEN = $"  {Fen}  ";
        row.Moves = " e2e4   e7e5 ";
        row.Themes = " opening ";

        Assert.True(
            Validator.TryValidateAndNormalize(row));

        Assert.Equal("Ab123", row.PuzzleId);
        Assert.Equal(Fen, row.FEN);
        Assert.Equal("e2e4 e7e5", row.Moves);
        Assert.Equal("opening", row.Themes);
    }

    private static CsvRow ValidRow()
    {
        return new CsvRow
        {
            PuzzleId = "Ab123",
            FEN = Fen,
            Moves = "e2e4 e7e5",
            Rating = 1200,
            Popularity = 5,
            Themes = "opening"
        };
    }
}
