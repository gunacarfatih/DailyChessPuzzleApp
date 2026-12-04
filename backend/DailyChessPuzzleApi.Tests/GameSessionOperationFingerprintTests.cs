using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Services.Games;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class GameSessionOperationFingerprintTests
{
    private static string Fingerprint(string move, int? index) =>
        GameSessionOperationFingerprint.Create(new GameSessionOperation
        {
            OperationId = Guid.NewGuid(), Type = GameSessionOperationType.Move,
            Move = move, ExpectedMoveIndex = index
        });

    [Fact]
    public void Equivalent_moves_share_a_fingerprint_across_request_ids()
    {
        var fingerprint = Fingerprint(" E7E5 ", 1);
        Assert.Equal(fingerprint, Fingerprint("e7e5", 1));
        Assert.NotEqual(fingerprint, Fingerprint("e7e5", null));
        Assert.NotEqual(fingerprint, Fingerprint("e7e5", 3));
        Assert.NotEqual(fingerprint, Fingerprint("e7e6", 1));
    }

    [Theory]
    [InlineData(GameSessionOperationType.Hint, "e7e5", 1)]
    [InlineData(GameSessionOperationType.Move, " ", 1)]
    [InlineData(GameSessionOperationType.Move, "e7e5", -1)]
    public void Invalid_requests_cannot_create_operation_records(GameSessionOperationType type, string move, int index)
    {
        var operation = new GameSessionOperation { OperationId = Guid.NewGuid(), Type = type, Move = move, ExpectedMoveIndex = index };
        Assert.ThrowsAny<ArgumentException>(() => GameSessionOperationFingerprint.Create(operation));
    }
}
