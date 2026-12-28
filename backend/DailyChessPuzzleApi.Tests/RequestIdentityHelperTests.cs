using System.Security.Claims;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Helpers;
using Microsoft.AspNetCore.Http;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class RequestIdentityHelperTests
{
    [Fact]
    public void Guest_without_authorization_is_allowed()
    {
        var context = CreateContext(
            authenticated: false);

        Assert.Null(
            RequestIdentityHelper.GetOptionalGameUserId(
                context,
                "USER_ID_NOT_FOUND"));
    }

    [Theory]
    [InlineData("12", null, 12)]
    [InlineData(null, "42", 42)]
    [InlineData("15", "99", 15)]
    public void Valid_identity_respects_claim_precedence(
        string? nameIdentifier,
        string? subject,
        int expected)
    {
        var context = CreateContext(
            authenticated: true,
            nameIdentifier,
            subject);

        var result =
            RequestIdentityHelper.GetOptionalGameUserId(
                context,
                "USER_ID_NOT_FOUND");

        Assert.Equal((int?)expected, result);
    }

    [Theory]
    [InlineData(false, true, null, null, "INVALID_ACCESS_TOKEN")]
    [InlineData(false, false, null, "AUTHENTICATION_REQUIRED", "AUTHENTICATION_REQUIRED")]
    [InlineData(true, false, "invalid", null, "USER_ID_NOT_FOUND")]
    [InlineData(true, false, "0", null, "USER_ID_NOT_FOUND")]
    [InlineData(true, false, "-1", null, "USER_ID_NOT_FOUND")]
    [InlineData(true, false, null, null, "USER_ID_NOT_FOUND")]
    public void Invalid_identity_preserves_expected_error_code(
        bool authenticated,
        bool authorizationHeader,
        string? claim,
        string? requiredErrorCode,
        string expectedErrorCode)
    {
        var context = CreateContext(
            authenticated,
            claim);

        if (authorizationHeader)
        {
            context.Request.Headers["Authorization"] =
                "Bearer invalid-test-token";
        }

        var exception = Assert.Throws<AppException>(() =>
            RequestIdentityHelper.GetOptionalGameUserId(
                context,
                "USER_ID_NOT_FOUND",
                requiredErrorCode));

        Assert.Equal(401, exception.StatusCode);
        Assert.Equal(expectedErrorCode, exception.ErrorCode);
    }

    [Theory]
    [InlineData("50", true, 50)]
    [InlineData("0", true, 0)]
    [InlineData("invalid", false, 0)]
    public void Claim_parser_preserves_original_parsing_semantics(
        string claim,
        bool expectedSuccess,
        int expectedValue)
    {
        var context = CreateContext(
            authenticated: true,
            claim);

        var success =
            RequestIdentityHelper.TryParseUserIdClaim(
                context.User,
                out var value);

        Assert.Equal(expectedSuccess, success);
        Assert.Equal(expectedValue, value);
    }

    [Theory]
    [InlineData(null, null)]
    [InlineData("", null)]
    [InlineData("   ", null)]
    [InlineData("  guest-123  ", "guest-123")]
    [InlineData("guest-123", "guest-123")]
    public void Client_id_normalization_is_consistent(
        string? input,
        string? expected)
    {
        Assert.Equal(
            expected,
            ClientIdHelper.Normalize(input));
    }

    [Theory]
    [InlineData(99, false)]
    [InlineData(100, false)]
    [InlineData(101, true)]
    public void Client_id_length_limit_remains_100(
        int length,
        bool expected)
    {
        var clientId = new string('a', length);

        Assert.Equal(
            expected,
            ClientIdHelper.IsTooLong(clientId));
    }

    private static DefaultHttpContext CreateContext(
        bool authenticated,
        string? nameIdentifier = null,
        string? subject = null)
    {
        var claims = new List<Claim>();

        if (nameIdentifier is not null)
        {
            claims.Add(
                new Claim(
                    ClaimTypes.NameIdentifier,
                    nameIdentifier));
        }

        if (subject is not null)
        {
            claims.Add(new Claim("sub", subject));
        }

        return new DefaultHttpContext
        {
            User = new ClaimsPrincipal(
                new ClaimsIdentity(
                    claims,
                    authenticated
                        ? "TestAuthentication"
                        : null))
        };
    }
}
