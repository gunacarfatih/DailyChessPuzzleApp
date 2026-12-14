using DailyChessPuzzleApi.DTOs.Rush;
using DailyChessPuzzleApi.Services.Rush;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class RushOperationFingerprintTests
{
    private static RushMoveRequest Request(
        int puzzleId = 1,
        long version = 0,
        string move = "e2e4")
    {
        return new RushMoveRequest
        {
            OperationId = Guid.NewGuid(),
            PuzzleId = puzzleId,
            Version = version,
            Move = move
        };
    }

    [Fact]
    public void Identical_payload_has_identical_fingerprint()
    {
        Assert.Equal(
            RushOperationFingerprint.Create(Request()),
            RushOperationFingerprint.Create(Request()));
    }

    [Fact]
    public void Different_operation_ids_do_not_change_fingerprint()
    {
        var first = Request();
        var second = Request();

        Assert.NotEqual(
            first.OperationId, second.OperationId);

        Assert.Equal(
            RushOperationFingerprint.Create(first),
            RushOperationFingerprint.Create(second));
    }

    [Fact]
    public void Different_puzzle_changes_fingerprint()
    {
        Assert.NotEqual(
            RushOperationFingerprint.Create(Request(1)),
            RushOperationFingerprint.Create(Request(2)));
    }

    [Fact]
    public void Different_version_changes_fingerprint()
    {
        Assert.NotEqual(
            RushOperationFingerprint.Create(Request(version: 0)),
            RushOperationFingerprint.Create(Request(version: 1)));
    }

    [Fact]
    public void Different_move_changes_fingerprint()
    {
        Assert.NotEqual(
            RushOperationFingerprint.Create(Request(move: "e2e4")),
            RushOperationFingerprint.Create(Request(move: "d2d4")));
    }

    [Fact]
    public void Different_promotion_changes_fingerprint()
    {
        Assert.NotEqual(
            RushOperationFingerprint.Create(Request(move: "e7e8q")),
            RushOperationFingerprint.Create(Request(move: "e7e8n")));
    }

    [Fact]
    public void Fingerprint_normalizes_move_text()
    {
        Assert.Equal(
            RushOperationFingerprint.Create(Request(move: "e2e4")),
            RushOperationFingerprint.Create(Request(move: " E2E4 ")));
    }

    [Fact]
    public void Fingerprint_is_sha256_hexadecimal()
    {
        var value = RushOperationFingerprint.Create(Request());

        Assert.Equal(64, value.Length);
        Assert.Matches("^[0-9A-Fa-f]{64}$", value);
    }
}