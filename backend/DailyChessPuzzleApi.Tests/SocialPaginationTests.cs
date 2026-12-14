using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Services.Social;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class SocialPaginationTests
{
    [Theory]
    [InlineData(1, 1)]
    [InlineData(1, 20)]
    [InlineData(1, 50)]
    [InlineData(10000, 50)]
    public void Valid_pagination_is_accepted(
        int page,
        int pageSize)
    {
        SocialPagination.Validate(page, pageSize);
    }

    [Theory]
    [InlineData(0, 20)]
    [InlineData(-1, 20)]
    [InlineData(10001, 20)]
    [InlineData(1, 0)]
    [InlineData(1, -1)]
    [InlineData(1, 51)]
    public void Invalid_pagination_is_rejected(
        int page,
        int pageSize)
    {
        Assert.Throws<AppException>(
            () => SocialPagination.Validate(
                page, pageSize));
    }

    [Fact]
    public void Extra_item_indicates_next_page()
    {
        var result = SocialPagination.Create(
            new List<int> { 1, 2, 3 },
            1,
            2);

        Assert.True(result.HasNextPage);
        Assert.Equal(1, result.Page);
        Assert.Equal(2, result.PageSize);
        Assert.Equal(new[] { 1, 2 }, result.Items);
    }

    [Fact]
    public void Exact_page_size_has_no_next_page()
    {
        var result = SocialPagination.Create(
            new List<int> { 1, 2 },
            1,
            2);

        Assert.False(result.HasNextPage);
        Assert.Equal(2, result.Items.Count);
    }

    [Fact]
    public void Empty_page_is_supported()
    {
        var result = SocialPagination.Create(
            new List<int>(),
            5,
            20);

        Assert.Empty(result.Items);
        Assert.False(result.HasNextPage);
        Assert.Equal(5, result.Page);
    }
}