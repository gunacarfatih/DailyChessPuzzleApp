using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Services;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging.Abstractions;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class ExternalIdentityConfigurationTests
{
    [Fact]
    public async Task Google_validation_requires_an_audience_and_honors_early_cancellation()
    {
        var validator = new GoogleTokenValidator(new ConfigurationBuilder().Build());
        await Assert.ThrowsAsync<OperationCanceledException>(() => validator.ValidateAsync("fixture", new CancellationToken(true)));
        var error = await Assert.ThrowsAsync<InvalidOperationException>(() => validator.ValidateAsync("fixture", default));
        Assert.Equal("GOOGLE_CLIENT_ID_NOT_CONFIGURED", error.Message);
    }

    [Theory]
    [InlineData("", "sender@example.test")]
    [InlineData("localhost", " ")]
    public async Task Both_email_challenges_report_unconfigured_delivery_before_opening_a_connection(string host, string from)
    {
        var configuration = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string,string?>
        {
            ["Email:Smtp:Host"] = host, ["Email:Smtp:FromEmail"] = from
        }).Build();
        var sender = new SmtpEmailSender(configuration, NullLogger<SmtpEmailSender>.Instance);
        var verification = await Assert.ThrowsAsync<AppException>(() => sender.SendVerificationCodeAsync("player@example.test","000001",default));
        var reset = await Assert.ThrowsAsync<AppException>(() => sender.SendPasswordResetCodeAsync("player@example.test","000002",default));
        Assert.Equal("EMAIL_DELIVERY_NOT_CONFIGURED", verification.ErrorCode);
        Assert.Equal(verification.ErrorCode, reset.ErrorCode);
    }
}
