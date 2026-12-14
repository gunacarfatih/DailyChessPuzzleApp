using DailyChessPuzzleApi.DTOs.Practice;
using DailyChessPuzzleApi.Models.Practice;
using DailyChessPuzzleApi.Services.Practice;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class PracticeOperationFingerprintTests
{
    private static PracticeActionRequest Request(
        int puzzleId = 1,
        long version = 0,
        PracticeActionType action = PracticeActionType.Move,
        string? move = "e2e4")
        => new()
        {
            OperationId = Guid.NewGuid(),
            PuzzleId = puzzleId,
            Version = version,
            Action = action,
            Move = move
        };

    [Fact]
    public void Same_payload_has_same_fingerprint()
    {
        Assert.Equal(
            PracticeOperationFingerprint.Create(Request()),
            PracticeOperationFingerprint.Create(Request()));
    }

    [Fact]
    public void Operation_id_does_not_change_fingerprint()
    {
        var first = Request();
        var second = Request();

        Assert.NotEqual(
            first.OperationId, second.OperationId);

        Assert.Equal(
            PracticeOperationFingerprint.Create(first),
            PracticeOperationFingerprint.Create(second));
    }

    [Fact]
    public void Different_puzzle_changes_fingerprint()
    {
        Assert.NotEqual(
            PracticeOperationFingerprint.Create(Request()),
            PracticeOperationFingerprint.Create(
                Request(puzzleId: 2)));
    }

    [Fact]
    public void Different_version_changes_fingerprint()
    {
        Assert.NotEqual(
            PracticeOperationFingerprint.Create(Request()),
            PracticeOperationFingerprint.Create(
                Request(version: 1)));
    }

    [Fact]
    public void Different_move_changes_fingerprint()
    {
        Assert.NotEqual(
            PracticeOperationFingerprint.Create(Request()),
            PracticeOperationFingerprint.Create(
                Request(move: "d2d4")));
    }

    [Fact]
    public void Different_action_changes_fingerprint()
    {
        Assert.NotEqual(
            PracticeOperationFingerprint.Create(
                Request(action: PracticeActionType.Hint, move: null)),
            PracticeOperationFingerprint.Create(
                Request(action: PracticeActionType.Skip, move: null)));
    }

    [Fact]
    public void Move_is_normalized()
    {
        Assert.Equal(
            PracticeOperationFingerprint.Create(Request()),
            PracticeOperationFingerprint.Create(
                Request(move: " E2E4 ")));
    }

    [Fact]
    public void Fingerprint_has_sha256_length()
    {
        var result =
            PracticeOperationFingerprint.Create(Request());

        Assert.Equal(64, result.Length);
    }
}