using System.ComponentModel.DataAnnotations;
using System.Net;
using System.Net.Http.Json;
using System.Reflection;
using System.Security.Claims;
using System.Text;
using System.Text.Json;
using DailyChessPuzzleApi.Controllers;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Extensions;
using DailyChessPuzzleApi.Middlewares;
using DailyChessPuzzleApi.Responses;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Http.Features;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ApplicationParts;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging.Abstractions;
using StackExchange.Redis;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class BackendSecurityOptimizationTests
{
    private const string CorrelationHeader = "X-Correlation-ID";

    private const string SensitiveValue =
        "internal-sensitive-test-value";

    // ---------------------------------------------------------
    // RATE LIMIT BOUNDARIES
    // ---------------------------------------------------------

    [Theory]
    [InlineData("puzzle-move", 30)]
    [InlineData("rush-move", 120)]
    [InlineData("practice-action", 60)]
    [InlineData("messaging-send", 60)]
    [InlineData("messaging-report", 5)]
    [InlineData("social-report", 5)]
    [InlineData("battle-action", 240)]
    [InlineData("battle-invitation", 15)]
    [InlineData("auth-account-delete-code", 5)]
    [InlineData("auth-account-delete", 5)]
    [InlineData("auth-login", 10)]
    public async Task Policy_rejects_requests_after_exact_permit_limit(
        string policy,
        int permitLimit)
    {
        await using var app = await CreateAppAsync();
        using var client = app.GetTestClient();

        await ConsumeAsync(
            client,
            policy,
            permitLimit);

        using var response = await SendLimitedAsync(
            client,
            policy);

        Assert.Equal(
            HttpStatusCode.TooManyRequests,
            response.StatusCode);

        Assert.True(
            response.Headers.TryGetValues(
                "Retry-After",
                out var retryValues));

        Assert.True(
            int.TryParse(
                Assert.Single(retryValues!),
                out var retryAfter));

        Assert.True(retryAfter > 0);

        Assert.True(response.Headers.CacheControl?.NoStore == true);

        using var json = await ReadJsonAsync(response);

        Assert.Equal(
            "RATE_LIMIT_EXCEEDED",
            json.RootElement.GetProperty("errorCode").GetString());

        Assert.False(
            json.RootElement.GetProperty("success").GetBoolean());

        Assert.Equal(
            429,
            json.RootElement.GetProperty("status").GetInt32());

        Assert.Equal(
            GetCorrelationId(response),
            json.RootElement.GetProperty("traceId").GetString());
    }

    // ---------------------------------------------------------
    // POLICY AND IDENTITY ISOLATION
    // ---------------------------------------------------------

    [Fact]
    public async Task Daily_rush_and_practice_have_independent_quotas()
    {
        await using var app = await CreateAppAsync();
        using var client = app.GetTestClient();

        await ConsumeAsync(client, "puzzle-move", 30);

        using var daily = await SendLimitedAsync(
            client, "puzzle-move");

        Assert.Equal(
            HttpStatusCode.TooManyRequests,
            daily.StatusCode);

        await ConsumeAsync(client, "rush-move", 120);

        using var rush = await SendLimitedAsync(
            client, "rush-move");

        Assert.Equal(
            HttpStatusCode.TooManyRequests,
            rush.StatusCode);

        await ConsumeAsync(client, "practice-action", 60);

        using var practice = await SendLimitedAsync(
            client, "practice-action");

        Assert.Equal(
            HttpStatusCode.TooManyRequests,
            practice.StatusCode);
    }

    [Fact]
    public async Task User_identity_is_independent_of_ip_and_claim_format()
    {
        await using var app = await CreateAppAsync();
        using var client = app.GetTestClient();

        await ConsumeAsync(
            client,
            "auth-account-delete",
            5,
            user: "1",
            ip: "192.0.2.10");

        using var sameUser = await SendLimitedAsync(
            client,
            "auth-account-delete",
            user: "001",
            ip: "192.0.2.20",
            subjectClaim: true);

        Assert.Equal(
            HttpStatusCode.TooManyRequests,
            sameUser.StatusCode);

        using var otherUser = await SendLimitedAsync(
            client,
            "auth-account-delete",
            user: "2",
            ip: "192.0.2.10");

        Assert.Equal(
            HttpStatusCode.OK,
            otherUser.StatusCode);
    }

    [Fact]
    public async Task Unauthenticated_claims_cannot_bypass_guest_quota()
    {
        await using var app = await CreateAppAsync();
        using var client = app.GetTestClient();

        await ConsumeAsync(
            client,
            "puzzle-move",
            30,
            user: null);

        using var unauthenticated = await SendLimitedAsync(
            client,
            "puzzle-move",
            user: "999",
            authenticated: false);

        Assert.Equal(
            HttpStatusCode.TooManyRequests,
            unauthenticated.StatusCode);

        using var authenticated = await SendLimitedAsync(
            client,
            "puzzle-move",
            user: "999",
            authenticated: true);

        Assert.Equal(
            HttpStatusCode.OK,
            authenticated.StatusCode);
    }

    [Fact]
    public async Task IPv4_and_mapped_IPv6_share_the_same_guest_limit()
    {
        await using var app = await CreateAppAsync();
        using var client = app.GetTestClient();

        await ConsumeAsync(
            client,
            "auth-register",
            5,
            user: null,
            ip: "192.0.2.10");

        using var mapped = await SendLimitedAsync(
            client,
            "auth-register",
            user: null,
            ip: "::ffff:192.0.2.10");

        Assert.Equal(
            HttpStatusCode.TooManyRequests,
            mapped.StatusCode);

        using var otherIp = await SendLimitedAsync(
            client,
            "auth-register",
            user: null,
            ip: "192.0.2.11");

        Assert.Equal(
            HttpStatusCode.OK,
            otherIp.StatusCode);
    }

    // ---------------------------------------------------------
    // REAL CONTROLLER POLICY MAPPING
    // ---------------------------------------------------------

    [Theory]
    [InlineData(typeof(RushController), "Move", "rush-move")]
    [InlineData(typeof(PracticeController), "Apply", "practice-action")]
    public void Controller_uses_expected_rate_limit_policy(
        Type controller,
        string methodName,
        string expectedPolicy)
    {
        var method = controller.GetMethod(methodName);

        Assert.NotNull(method);

        var attribute = method!.GetCustomAttribute<
            EnableRateLimitingAttribute>();

        Assert.NotNull(attribute);

        Assert.Equal(
            expectedPolicy,
            attribute!.PolicyName);
    }

    // ---------------------------------------------------------
    // ERROR CONTRACT AND INFORMATION DISCLOSURE
    // ---------------------------------------------------------

    [Theory]
    [InlineData("/failure/argument", 400, "BAD_REQUEST")]
    [InlineData("/failure/unauthorized", 401, "UNAUTHORIZED")]
    [InlineData("/failure/bad-http", 413, "BAD_REQUEST")]
    [InlineData("/failure/domain", 409, "TEST_DOMAIN_CONFLICT")]
    [InlineData("/api/puzzle/test-failure", 503, "GAME_SESSION_UNAVAILABLE")]
    [InlineData("/failure/redis", 500, "INTERNAL_SERVER_ERROR")]
    [InlineData("/failure/cancelled", 500, "INTERNAL_SERVER_ERROR")]
    public async Task Errors_preserve_contract_without_internal_details(
        string path,
        int expectedStatus,
        string expectedErrorCode)
    {
        await using var app = await CreateAppAsync();
        using var client = app.GetTestClient();

        using var response = await client.GetAsync(path);

        Assert.Equal(
            expectedStatus,
            (int)response.StatusCode);

        Assert.True(
            response.Headers.CacheControl?.NoStore == true);

        var body = await response.Content.ReadAsStringAsync();

        Assert.DoesNotContain(
            SensitiveValue,
            body,
            StringComparison.Ordinal);

        Assert.DoesNotContain(
            "stackTrace",
            body,
            StringComparison.OrdinalIgnoreCase);

        using var json = JsonDocument.Parse(body);

        var root = json.RootElement;

        Assert.False(root.GetProperty("success").GetBoolean());

        Assert.Equal(
            expectedStatus,
            root.GetProperty("status").GetInt32());

        Assert.Equal(
            expectedErrorCode,
            root.GetProperty("errorCode").GetString());

        Assert.Equal(
            JsonValueKind.Null,
            root.GetProperty("data").ValueKind);

        Assert.Equal(
            GetCorrelationId(response),
            root.GetProperty("traceId").GetString());
    }

    // ---------------------------------------------------------
    // CORRELATION ID
    // ---------------------------------------------------------

    [Fact]
    public async Task Correlation_id_survives_header_clear_before_error()
    {
        await using var app = await CreateAppAsync();
        using var client = app.GetTestClient();

        using var request = new HttpRequestMessage(
            HttpMethod.Get,
            "/failure/clear-headers");

        const string correlationId =
            "security-header-clear-test";

        request.Headers.Add(
            CorrelationHeader,
            correlationId);

        using var response = await client.SendAsync(request);

        using var json = await ReadJsonAsync(response);

        Assert.Equal(
            HttpStatusCode.InternalServerError,
            response.StatusCode);

        Assert.Equal(
            correlationId,
            GetCorrelationId(response));

        Assert.Equal(
            correlationId,
            json.RootElement.GetProperty("traceId").GetString());
    }

    [Fact]
    public async Task Multiple_correlation_values_are_replaced()
    {
        await using var app = await CreateAppAsync();
        using var client = app.GetTestClient();

        using var request = new HttpRequestMessage(
            HttpMethod.Get,
            "/failure/argument");

        Assert.True(
            request.Headers.TryAddWithoutValidation(
                CorrelationHeader,
                new[] { "first-id", "second-id" }));

        using var response = await client.SendAsync(request);

        var generatedId = GetCorrelationId(response);

        Assert.True(Guid.TryParse(generatedId, out _));

        using var json = await ReadJsonAsync(response);

        Assert.Equal(
            generatedId,
            json.RootElement.GetProperty("traceId").GetString());
    }

    // ---------------------------------------------------------
    // VALIDATION
    // ---------------------------------------------------------

    [Fact]
    public async Task Json_conversion_errors_hide_internal_details()
    {
        await using var app = await CreateAppAsync();
        using var client = app.GetTestClient();

        using var content = new StringContent(
            "{\"count\":\"internal-sensitive-test-value\"}",
            Encoding.UTF8,
            "application/json");

        using var response = await client.PostAsync(
            "/test-security/model",
            content);

        var errors = await AssertValidationErrorAsync(response);

        Assert.DoesNotContain(
            errors,
            error => error.Contains(
                SensitiveValue,
                StringComparison.Ordinal));

        Assert.DoesNotContain(
            errors,
            error => error.Contains(
                "System.Int32",
                StringComparison.Ordinal));
    }

    [Fact]
    public async Task Query_binding_errors_do_not_echo_invalid_value()
    {
        await using var app = await CreateAppAsync();
        using var client = app.GetTestClient();

        using var response = await client.GetAsync(
            "/test-security/query?value=" + SensitiveValue);

        var errors = await AssertValidationErrorAsync(response);

        Assert.DoesNotContain(
            errors,
            error => error.Contains(
                SensitiveValue,
                StringComparison.Ordinal));
    }

    [Fact]
    public async Task Explicit_data_annotation_messages_are_preserved()
    {
        await using var app = await CreateAppAsync();
        using var client = app.GetTestClient();

        using var response = await client.PostAsJsonAsync(
            "/test-security/model",
            new { count = 0 });

        var errors = await AssertValidationErrorAsync(response);

        Assert.Contains(
            "Count must be between 1 and 10.",
            errors);
    }

    // ---------------------------------------------------------
    // CACHE BEHAVIOR
    // ---------------------------------------------------------

    [Fact]
    public async Task Successful_response_preserves_cache_policy()
    {
        await using var app = await CreateAppAsync();
        using var client = app.GetTestClient();

        using var response = await client.GetAsync("/cache");

        Assert.Equal(
            HttpStatusCode.OK,
            response.StatusCode);

        Assert.True(
            response.Headers.CacheControl?.Public == true);

        Assert.Equal(
            TimeSpan.FromMinutes(10),
            response.Headers.CacheControl?.MaxAge);

        Assert.False(
            response.Headers.CacheControl?.NoStore == true);
    }

    // ---------------------------------------------------------
    // REQUEST CANCELLATION
    // ---------------------------------------------------------

    [Fact]
    public async Task Aborted_request_does_not_write_error_response()
    {
        using var cancellation = new CancellationTokenSource();
        cancellation.Cancel();

        var lifetime = new TestRequestLifetimeFeature
        {
            RequestAborted = cancellation.Token
        };

        var context = new DefaultHttpContext();

        context.Features.Set<IHttpRequestLifetimeFeature>(
            lifetime);

        using var body = new MemoryStream();

        context.Response.Body = body;

        var middleware = new GlobalExceptionMiddleware(
            _ => Task.FromException(
                new OperationCanceledException(
                    cancellation.Token)),
            NullLogger<GlobalExceptionMiddleware>.Instance);

        await middleware.InvokeAsync(context);

        Assert.True(lifetime.AbortCalled);

        Assert.Equal(0L, body.Length);
    }

    // ---------------------------------------------------------
    // TEST SERVER
    // ---------------------------------------------------------

    private static async Task<WebApplication> CreateAppAsync()
    {
        var builder = WebApplication.CreateBuilder();

        builder.WebHost.UseTestServer();

        builder.Services
            .AddApplicationRateLimiting()
            .AddMessagingRateLimits()
            .AddSocialRateLimits()
            .AddBattleRateLimits()
            .AddApplicationControllers()
            .AddApplicationValidation();

        builder.Services
            .AddControllers()
            .ConfigureApplicationPartManager(manager =>
            {
                manager.ApplicationParts.Clear();

                manager.ApplicationParts.Add(
                    new AssemblyPart(
                        typeof(SecurityValidationTestController)
                            .Assembly));
            });

        var app = builder.Build();

        app.UseMiddleware<CorrelationIdMiddleware>();
        app.UseMiddleware<GlobalExceptionMiddleware>();

        app.Use(async (context, next) =>
        {
            var ip = context.Request.Headers[
                "X-Test-IP"].ToString();

            context.Connection.RemoteIpAddress =
                IPAddress.Parse(
                    string.IsNullOrWhiteSpace(ip)
                        ? "192.0.2.10"
                        : ip);

            var user = context.Request.Headers[
                "X-Test-User"].ToString();

            if (!string.IsNullOrWhiteSpace(user))
            {
                var claimType =
                    context.Request.Headers["X-Test-Subject"] == "1"
                        ? "sub"
                        : ClaimTypes.NameIdentifier;

                var authenticationType =
                    context.Request.Headers["X-Test-Anonymous"] == "1"
                        ? null
                        : "TestAuthentication";

                context.User = new ClaimsPrincipal(
                    new ClaimsIdentity(
                        new[] { new Claim(claimType, user) },
                        authenticationType));
            }

            await next(context);
        });

        app.UseRouting();
        app.UseRateLimiter();

        var policies = new[]
        {
            "puzzle-move",
            "rush-move",
            "practice-action",
            "messaging-send",
            "messaging-report",
            "social-report",
            "battle-action",
            "battle-invitation",
            "auth-account-delete-code",
            "auth-account-delete",
            "auth-login",
            "auth-register"
        };

        foreach (var policy in policies)
        {
            app.MapGet(
                    "/limit/" + policy,
                    () => Results.Ok())
                .RequireRateLimiting(policy);
        }

        app.MapGet(
            "/failure/{kind}",
            (HttpContext context, string kind) =>
                ThrowTestException(context, kind));

        app.MapGet(
            "/api/puzzle/test-failure",
            (HttpContext context) =>
                ThrowTestException(context, "redis"));

        app.MapGet("/cache", (HttpContext context) =>
        {
            context.Response.Headers["Cache-Control"] =
                "public, max-age=600";

            return Results.Ok();
        });

        app.MapControllers();

        await app.StartAsync();

        return app;
    }

    private static IResult ThrowTestException(
        HttpContext context,
        string kind)
    {
        if (kind == "clear-headers")
        {
            context.Response.Clear();

            throw new InvalidOperationException(
                SensitiveValue);
        }

        throw kind switch
        {
            "argument" =>
                new ArgumentException(SensitiveValue),

            "unauthorized" =>
                new UnauthorizedAccessException(SensitiveValue),

            "bad-http" =>
                new BadHttpRequestException(
                    SensitiveValue,
                    StatusCodes.Status413PayloadTooLarge),

            "domain" =>
                new AppException(409, "TEST_DOMAIN_CONFLICT"),

            "redis" =>
                new RedisConnectionException(
                    ConnectionFailureType.SocketFailure,
                    CommandFlags.None,
                    SensitiveValue),

            "cancelled" =>
                new OperationCanceledException(SensitiveValue),

            _ =>
                new InvalidOperationException(SensitiveValue)
        };
    }

    private static async Task ConsumeAsync(
        HttpClient client,
        string policy,
        int count,
        string? user = "1",
        string ip = "192.0.2.10")
    {
        for (var index = 0; index < count; index++)
        {
            using var response = await SendLimitedAsync(
                client,
                policy,
                user,
                ip);

            Assert.True(
                response.StatusCode == HttpStatusCode.OK,
                $"Policy: {policy}; request: {index + 1}/{count}; " +
                $"status: {(int)response.StatusCode}");
        }
    }

    private static async Task<HttpResponseMessage> SendLimitedAsync(
        HttpClient client,
        string policy,
        string? user = "1",
        string ip = "192.0.2.10",
        bool authenticated = true,
        bool subjectClaim = false)
    {
        using var request = new HttpRequestMessage(
            HttpMethod.Get,
            "/limit/" + policy);

        request.Headers.Add("X-Test-IP", ip);

        if (user is not null)
        {
            request.Headers.Add("X-Test-User", user);
        }

        if (!authenticated)
        {
            request.Headers.Add("X-Test-Anonymous", "1");
        }

        if (subjectClaim)
        {
            request.Headers.Add("X-Test-Subject", "1");
        }

        return await client.SendAsync(request);
    }

    private static async Task<string[]> AssertValidationErrorAsync(
        HttpResponseMessage response)
    {
        Assert.Equal(
            HttpStatusCode.BadRequest,
            response.StatusCode);

        Assert.True(
            response.Headers.CacheControl?.NoStore == true);

        using var json = await ReadJsonAsync(response);

        Assert.Equal(
            "VALIDATION_ERROR",
            json.RootElement.GetProperty("errorCode").GetString());

        var errors = json.RootElement
            .GetProperty("errors")
            .EnumerateArray()
            .Select(x => x.GetString()!)
            .ToArray();

        Assert.NotEmpty(errors);

        return errors;
    }

    private static async Task<JsonDocument> ReadJsonAsync(
        HttpResponseMessage response)
    {
        var body = await response.Content.ReadAsStringAsync();

        return JsonDocument.Parse(body);
    }

    private static string GetCorrelationId(
        HttpResponseMessage response)
    {
        Assert.True(
            response.Headers.TryGetValues(
                CorrelationHeader,
                out var values));

        return Assert.Single(values!);
    }

    private sealed class TestRequestLifetimeFeature
        : IHttpRequestLifetimeFeature
    {
        public CancellationToken RequestAborted { get; set; }

        public bool AbortCalled { get; private set; }

        public void Abort()
        {
            AbortCalled = true;
        }
    }
}

// ---------------------------------------------------------
// ISOLATED VALIDATION CONTROLLER
// ---------------------------------------------------------

[ApiController]
[Route("test-security")]
public sealed class SecurityValidationTestController
    : ControllerBase
{
    [HttpPost("model")]
    public IActionResult Model(
        [FromBody] SecurityValidationRequest request)
    {
        return Ok(request);
    }

    [HttpGet("query")]
    public IActionResult Query([FromQuery] int value)
    {
        return Ok(value);
    }
}

public sealed class SecurityValidationRequest
{
    [Range(1, 10, ErrorMessage = "Count must be between 1 and 10.")]
    public int Count { get; init; }
}
