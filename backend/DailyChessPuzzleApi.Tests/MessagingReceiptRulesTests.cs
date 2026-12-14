using DailyChessPuzzleApi.Models.Messaging;
using DailyChessPuzzleApi.Services.Messaging;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class MessagingReceiptRulesTests
{
    [Theory]
    [InlineData(-1, 10, false)]
    [InlineData(0, 10, true)]
    [InlineData(1, 10, true)]
    [InlineData(10, 10, true)]
    [InlineData(11, 10, false)]
    [InlineData(0, 0, true)]
    [InlineData(1, 0, false)]
    public void Sequence_must_be_within_bounds(
        long sequence,
        long maximum,
        bool expected)
    {
        Assert.Equal(
            expected,
            MessageReceiptRules.IsValidSequence(
                sequence, maximum));
    }

    [Theory]
    [InlineData(0, 5, 5)]
    [InlineData(5, 3, 5)]
    [InlineData(5, 5, 5)]
    [InlineData(5, 10, 10)]
    public void Receipts_never_move_backwards(
        long current,
        long requested,
        long expected)
    {
        Assert.Equal(
            expected,
            MessageReceiptRules.Advance(
                current, requested));
    }

    [Theory]
    [InlineData(5, 0, 0, MessageDeliveryStatus.Sent)]
    [InlineData(5, 4, 3, MessageDeliveryStatus.Sent)]
    [InlineData(5, 5, 4, MessageDeliveryStatus.Delivered)]
    [InlineData(5, 10, 4, MessageDeliveryStatus.Delivered)]
    [InlineData(5, 5, 5, MessageDeliveryStatus.Read)]
    [InlineData(5, 10, 8, MessageDeliveryStatus.Read)]
    public void Delivery_status_is_resolved_correctly(
        long sequence,
        long delivered,
        long read,
        MessageDeliveryStatus expected)
    {
        Assert.Equal(
            expected,
            MessageReceiptRules.GetStatus(
                sequence, delivered, read));
    }
}