using System.Collections.Immutable;
using DailyChessPuzzleApi.Services.Games;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class PuzzleMoveValidatorTests
{
    private readonly PuzzleMoveValidator _validator = new();

    private static readonly ImmutableArray<string> Moves =
        ImmutableArray.Create(
            "e7e5",
            "g1f3",
            "b8c6",
            "f1b5");

    [Theory]
    [InlineData(0)]
    [InlineData(1)]
    [InlineData(2)]
    [InlineData(3)]
    public void IsValidMoveIndex_ValidIndex_ReturnsTrue(
        int index)
    {
        Assert.True(
            _validator.IsValidMoveIndex(Moves, index));
    }

    [Theory]
    [InlineData(-1)]
    [InlineData(4)]
    [InlineData(100)]
    [InlineData(int.MinValue)]
    [InlineData(int.MaxValue)]
    public void IsValidMoveIndex_InvalidIndex_ReturnsFalse(
        int index)
    {
        Assert.False(
            _validator.IsValidMoveIndex(Moves, index));
    }

    [Fact]
    public void IsValidMoveIndex_EmptyMoves_ReturnsFalse()
    {
        Assert.False(
            _validator.IsValidMoveIndex(
                ImmutableArray<string>.Empty, 0));
    }

    [Fact]
    public void IsValidMoveIndex_DefaultMoves_ReturnsFalse()
    {
        Assert.False(
            _validator.IsValidMoveIndex(default, 0));
    }

    [Theory]
    [InlineData(0, "e7e5")]
    [InlineData(1, "g1f3")]
    [InlineData(2, "b8c6")]
    [InlineData(3, "f1b5")]
    public void IsCorrectMove_ExpectedMove_ReturnsTrue(
        int index,
        string move)
    {
        Assert.True(
            _validator.IsCorrectMove(Moves, index, move));
    }

    [Theory]
    [InlineData("G1F3")]
    [InlineData("g1F3")]
    [InlineData(" g1f3 ")]
    [InlineData("\tg1f3\n")]
    public void IsCorrectMove_NormalizedMove_ReturnsTrue(
        string move)
    {
        Assert.True(
            _validator.IsCorrectMove(Moves, 1, move));
    }

    [Theory]
    [InlineData("g1h3")]
    [InlineData("e2e4")]
    [InlineData("b8c6")]
    [InlineData("f1b5")]
    [InlineData("invalid")]
    [InlineData("g1")]
    [InlineData("g1f3extra")]
    public void IsCorrectMove_WrongMove_ReturnsFalse(
        string move)
    {
        Assert.False(
            _validator.IsCorrectMove(Moves, 1, move));
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData(" ")]
    [InlineData("\t")]
    [InlineData("\n")]
    public void IsCorrectMove_EmptyMove_ReturnsFalse(
        string? move)
    {
        Assert.False(
            _validator.IsCorrectMove(Moves, 1, move));
    }

    [Theory]
    [InlineData(-1)]
    [InlineData(4)]
    [InlineData(int.MinValue)]
    [InlineData(int.MaxValue)]
    public void IsCorrectMove_InvalidIndex_ReturnsFalse(
        int index)
    {
        Assert.False(
            _validator.IsCorrectMove(Moves, index, "g1f3"));
    }

    [Fact]
    public void IsCorrectMove_EmptyMoves_ReturnsFalse()
    {
        Assert.False(
            _validator.IsCorrectMove(
                ImmutableArray<string>.Empty,
                0,
                "e2e4"));
    }

    [Fact]
    public void IsCorrectMove_DefaultMoves_ReturnsFalse()
    {
        Assert.False(
            _validator.IsCorrectMove(default, 0, "e2e4"));
    }

    [Theory]
    [InlineData("e7e8q")]
    [InlineData("E7E8Q")]
    [InlineData(" e7e8q ")]
    public void IsCorrectMove_CorrectPromotion_ReturnsTrue(
        string move)
    {
        var moves = ImmutableArray.Create("e7e8q");

        Assert.True(
            _validator.IsCorrectMove(moves, 0, move));
    }

    [Theory]
    [InlineData("e7e8")]
    [InlineData("e7e8r")]
    [InlineData("e7e8b")]
    [InlineData("e7e8n")]
    public void IsCorrectMove_WrongPromotion_ReturnsFalse(
        string move)
    {
        var moves = ImmutableArray.Create("e7e8q");

        Assert.False(
            _validator.IsCorrectMove(moves, 0, move));
    }
}