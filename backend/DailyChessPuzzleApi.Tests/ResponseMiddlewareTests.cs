
using System.Net;
using System.Text.Json;

using DailyChessPuzzleApi.Middlewares;
using DailyChessPuzzleApi.Responses;

using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.Hosting;

using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class ResponseMiddlewareTests
{
    private const string HeaderName = "X-Correlation-ID";

    // ---------------------------------------------------------
    // SUCCESS RESPONSE
    // ---------------------------------------------------------

    [Fact]
    public async Task Successful_response_uses_standard_envelope()
    {
        using var host = await CreateHostAsync(
            WriteSuccessAsync);

        using var client = host.GetTestClient();

        using var response = await client.GetAsync("/");

        using var json = await ReadResponseAsync(response);

        var root = json.RootElement;

        AssertEnvelope(
            response,
            root,
            HttpStatusCode.OK,
            expectedSuccess: true,
            expectedErrorCode: null);

        Assert.Equal(
            JsonValueKind.Object,
            root.GetProperty("data").ValueKind);

        Assert.Equal(
            "test-value",
            root.GetProperty("data")
                .GetProperty("value")
                .GetString());

        Assert.Equal(
            JsonValueKind.Null,
            root.GetProperty("errors").ValueKind);
    }

    // ---------------------------------------------------------
    // CORRELATION ID
    // ---------------------------------------------------------

    [Fact]
    public async Task Missing_correlation_id_is_generated()
    {
        using var host = await CreateHostAsync(
            WriteSuccessAsync);

        using var client = host.GetTestClient();

        using var response = await client.GetAsync("/");

        using var json = await ReadResponseAsync(response);

        var correlationId = GetCorrelationId(response);

        Assert.True(
            Guid.TryParse(correlationId, out _));

        Assert.Equal(
            correlationId,
            json.RootElement
                .GetProperty("traceId")
                .GetString());
    }

    [Theory]
    [InlineData("checkrix-request-123")]
    [InlineData("ABC_xyz.123-456")]
    [InlineData("a")]
    public async Task Valid_correlation_id_is_preserved(
        string correlationId)
    {
        using var host = await CreateHostAsync(
            WriteSuccessAsync);

        using var client = host.GetTestClient();

        using var response = await SendAsync(
            client,
            correlationId);

        using var json = await ReadResponseAsync(response);

        Assert.Equal(
            correlationId,
            GetCorrelationId(response));

        Assert.Equal(
            correlationId,
            json.RootElement
                .GetProperty("traceId")
                .GetString());
    }

    [Fact]
    public async Task Correlation_id_of_exactly_100_characters_is_accepted()
    {
        using var host = await CreateHostAsync(
            WriteSuccessAsync);

        using var client = host.GetTestClient();

        var correlationId = new string('a', 100);

        using var response = await SendAsync(
            client,
            correlationId);

        using var json = await ReadResponseAsync(response);

        Assert.Equal(
            correlationId,
            GetCorrelationId(response));

        Assert.Equal(
            correlationId,
            json.RootElement
                .GetProperty("traceId")
                .GetString());
    }

    [Theory]
    [InlineData("")]
    [InlineData("   ")]
    [InlineData("invalid id")]
    [InlineData("invalid/id")]
    [InlineData("invalid:id")]
    [InlineData("invalid@id")]
    [InlineData("invalid,id")]
    public async Task Invalid_correlation_id_is_replaced(
        string correlationId)
    {
        using var host = await CreateHostAsync(
            WriteSuccessAsync);

        using var client = host.GetTestClient();

        using var response = await SendAsync(
            client,
            correlationId);

        using var json = await ReadResponseAsync(response);

        var generatedId = GetCorrelationId(response);

        Assert.NotEqual(
            correlationId,
            generatedId);

        Assert.True(
            Guid.TryParse(generatedId, out _));

        Assert.Equal(
            generatedId,
            json.RootElement
                .GetProperty("traceId")
                .GetString());
    }

    [Fact]
    public async Task Correlation_id_longer_than_100_characters_is_replaced()
    {
        using var host = await CreateHostAsync(
            WriteSuccessAsync);

        using var client = host.GetTestClient();

        var correlationId = new string('a', 101);

        using var response = await SendAsync(
            client,
            correlationId);

        using var json = await ReadResponseAsync(response);

        var generatedId = GetCorrelationId(response);

        Assert.NotEqual(
            correlationId,
            generatedId);

        Assert.True(
            Guid.TryParse(generatedId, out _));

        Assert.Equal(
            generatedId,
            json.RootElement
                .GetProperty("traceId")
                .GetString());
    }

    [Fact]
    public async Task Non_ascii_correlation_id_is_replaced()
    {
        var context = new DefaultHttpContext();

        const string invalidId = "checkrix-çözüm";

        context.Request.Headers[HeaderName] = invalidId;

        var middleware = new CorrelationIdMiddleware(
            _ => Task.CompletedTask);

        await middleware.InvokeAsync(context);

        var generatedId = context.Response
            .Headers[HeaderName]
            .ToString();

        Assert.NotEqual(
            invalidId,
            generatedId);

        Assert.True(
            Guid.TryParse(generatedId, out _));
    }

    [Fact]
    public async Task Independent_requests_receive_different_generated_ids()
    {
        using var host = await CreateHostAsync(
            WriteSuccessAsync);

        using var client = host.GetTestClient();

        using var first = await client.GetAsync("/");

        using var second = await client.GetAsync("/");

        var firstId = GetCorrelationId(first);
        var secondId = GetCorrelationId(second);

        Assert.True(Guid.TryParse(firstId, out _));
        Assert.True(Guid.TryParse(secondId, out _));

        Assert.NotEqual(firstId, secondId);
    }

    [Fact]
    public async Task Correlation_header_is_restored_after_response_clear()
    {
        using var host = await CreateHostAsync(
            async context =>
            {
                var response = ResponseFactory.Success(
                    context,
                    "Success",
                    new { value = "test-value" });

                context.Response.Clear();

                Assert.False(
                    context.Response.Headers
                        .ContainsKey(HeaderName));

                await context.Response
                    .WriteAsJsonAsync(response);
            });

        using var client = host.GetTestClient();

        const string correlationId =
            "restore-header-test";

        using var response = await SendAsync(
            client,
            correlationId);

        using var json = await ReadResponseAsync(response);

        Assert.Equal(
            correlationId,
            GetCorrelationId(response));

        Assert.Equal(
            correlationId,
            json.RootElement
                .GetProperty("traceId")
                .GetString());
    }

    // ---------------------------------------------------------
    // EXCEPTION RESPONSES
    // ---------------------------------------------------------

    [Theory]
    [InlineData("argument", 400, "BAD_REQUEST")]
    [InlineData("unauthorized", 401, "UNAUTHORIZED")]
    [InlineData("not-found", 404, "RESOURCE_NOT_FOUND")]
    [InlineData("unexpected", 500, "INTERNAL_SERVER_ERROR")]
    public async Task Exceptions_use_standard_error_envelope(
        string exceptionType,
        int expectedStatus,
        string expectedErrorCode)
    {
        const string sensitiveMessage =
            "internal-database-details-must-not-leak";

        using var host = await CreateHostAsync(
            _ => Task.FromException(
                CreateException(
                    exceptionType,
                    sensitiveMessage)));

        using var client = host.GetTestClient();

        const string correlationId =
            "exception-response-test";

        using var response = await SendAsync(
            client,
            correlationId);

        using var json = await ReadResponseAsync(response);

        var root = json.RootElement;

        AssertEnvelope(
            response,
            root,
            (HttpStatusCode)expectedStatus,
            expectedSuccess: false,
            expectedErrorCode);

        Assert.Equal(
            correlationId,
            GetCorrelationId(response));

        Assert.Equal(
            correlationId,
            root.GetProperty("traceId").GetString());

        Assert.Equal(
            JsonValueKind.Null,
            root.GetProperty("data").ValueKind);

        Assert.Equal(
            JsonValueKind.Null,
            root.GetProperty("errors").ValueKind);

        var body = await response.Content
            .ReadAsStringAsync();

        Assert.DoesNotContain(
            sensitiveMessage,
            body);

        Assert.DoesNotContain(
            "stackTrace",
            body,
            StringComparison.OrdinalIgnoreCase);
    }

    [Fact]
    public async Task Unexpected_error_preserves_generated_correlation_id()
    {
        using var host = await CreateHostAsync(
            _ => Task.FromException(
                new InvalidOperationException(
                    "Unexpected test failure")));

        using var client = host.GetTestClient();

        using var response = await client.GetAsync("/");

        using var json = await ReadResponseAsync(response);

        AssertEnvelope(
            response,
            json.RootElement,
            HttpStatusCode.InternalServerError,
            expectedSuccess: false,
            expectedErrorCode: "INTERNAL_SERVER_ERROR");

        Assert.True(
            Guid.TryParse(
                GetCorrelationId(response),
                out _));
    }

    [Fact]
    public async Task Unexpected_error_clears_partial_response_headers()
    {
        using var host = await CreateHostAsync(
            context =>
            {
                context.Response.Headers[
                    "X-Internal-Test-Header"] = "internal";

                context.Response.StatusCode = 202;

                return Task.FromException(
                    new InvalidOperationException(
                        "Unexpected test failure"));
            });

        using var client = host.GetTestClient();

        const string correlationId =
            "clear-response-test";

        using var response = await SendAsync(
            client,
            correlationId);

        using var json = await ReadResponseAsync(response);

        AssertEnvelope(
            response,
            json.RootElement,
            HttpStatusCode.InternalServerError,
            expectedSuccess: false,
            expectedErrorCode: "INTERNAL_SERVER_ERROR");

        Assert.False(
            response.Headers.Contains(
                "X-Internal-Test-Header"));

        Assert.Equal(
            correlationId,
            GetCorrelationId(response));
    }

    // ---------------------------------------------------------
    // RESPONSE FACTORY
    // ---------------------------------------------------------

    [Fact]
    public void Response_factory_falls_back_to_trace_identifier()
    {
        var context = new DefaultHttpContext
        {
            TraceIdentifier = "aspnet-trace-test"
        };

        var response = ResponseFactory.Success(
            context,
            "Success",
            new { value = 1 });

        Assert.Equal(
            "aspnet-trace-test",
            response.TraceId);
    }

    [Fact]
    public void Response_factory_prefers_correlation_header()
    {
        var context = new DefaultHttpContext
        {
            TraceIdentifier = "aspnet-trace-test"
        };

        context.Response.Headers[HeaderName] =
            "checkrix-trace-test";

        var response = ResponseFactory.Success(
            context,
            "Success",
            new { value = 1 });

        Assert.Equal(
            "checkrix-trace-test",
            response.TraceId);
    }

    [Fact]
    public void Response_factory_preserves_validation_errors()
    {
        var context = new DefaultHttpContext();

        var errors = new List<string>
        {
            "First validation error",
            "Second validation error"
        };

        var response = ResponseFactory.Failure<object>(
            context,
            "Validation failed",
            400,
            "VALIDATION_ERROR",
            errors);

        Assert.False(response.Success);

        Assert.Equal(400, response.Status);

        Assert.Equal(
            "VALIDATION_ERROR",
            response.ErrorCode);

        Assert.Null(response.Data);

        Assert.Equal(
            errors.ToArray(),
            response.Errors!.ToArray());
    }

    [Fact]
    public void Response_factory_preserves_custom_success_status()
    {
        var context = new DefaultHttpContext();

        var response = ResponseFactory.Success(
            context,
            "Created",
            new { id = 1 },
            status: 201);

        Assert.True(response.Success);

        Assert.Equal(201, response.Status);

        Assert.Null(response.ErrorCode);

        Assert.Null(response.Errors);

        Assert.NotNull(response.Data);
    }

    [Fact]
    public async Task Response_timestamp_is_current_utc_time()
    {
        using var host = await CreateHostAsync(
            WriteSuccessAsync);

        using var client = host.GetTestClient();

        var before = DateTimeOffset.UtcNow;

        using var response = await client.GetAsync("/");

        var after = DateTimeOffset.UtcNow;

        using var json = await ReadResponseAsync(response);

        var timestampElement = json.RootElement
            .GetProperty("timestamp");

        Assert.True(
            timestampElement.TryGetDateTimeOffset(
                out var timestamp));

        Assert.Equal(
            TimeSpan.Zero,
            timestamp.Offset);

        Assert.InRange(
            timestamp,
            before.AddSeconds(-1),
            after.AddSeconds(1));
    }

    // ---------------------------------------------------------
    // HELPERS
    // ---------------------------------------------------------

    private static Task<IHost> CreateHostAsync(
        RequestDelegate endpoint)
    {
        return new HostBuilder()
            .ConfigureWebHost(webHost =>
            {
                webHost.UseTestServer();

                webHost.Configure(app =>
                {
                    app.UseMiddleware<
                        CorrelationIdMiddleware>();

                    app.UseMiddleware<
                        GlobalExceptionMiddleware>();

                    app.Run(endpoint);
                });
            })
            .StartAsync();
    }

    private static Task WriteSuccessAsync(
        HttpContext context)
    {
        var response = ResponseFactory.Success(
            context,
            "Success",
            new { value = "test-value" });

        return context.Response.WriteAsJsonAsync(
            response);
    }

    private static Exception CreateException(
        string exceptionType,
        string message)
    {
        return exceptionType switch
        {
            "argument" =>
                new ArgumentException(message),

            "unauthorized" =>
                new UnauthorizedAccessException(message),

            "not-found" =>
                new KeyNotFoundException(message),

            "unexpected" =>
                new InvalidOperationException(message),

            _ => throw new ArgumentOutOfRangeException(
                nameof(exceptionType))
        };
    }

    private static async Task<HttpResponseMessage> SendAsync(
        HttpClient client,
        string correlationId)
    {
        using var request = new HttpRequestMessage(
            HttpMethod.Get,
            "/");

        Assert.True(
            request.Headers.TryAddWithoutValidation(
                HeaderName,
                correlationId));

        return await client.SendAsync(request);
    }

    private static async Task<JsonDocument> ReadResponseAsync(
        HttpResponseMessage response)
    {
        Assert.Equal(
            "application/json",
            response.Content.Headers.ContentType?.MediaType);

        var body = await response.Content
            .ReadAsStringAsync();

        return JsonDocument.Parse(body);
    }

    private static string GetCorrelationId(
        HttpResponseMessage response)
    {
        Assert.True(
            response.Headers.TryGetValues(
                HeaderName,
                out var values));

        var correlationId = Assert.Single(values!);

        Assert.False(
            string.IsNullOrWhiteSpace(correlationId));

        return correlationId;
    }

    private static void AssertEnvelope(
        HttpResponseMessage response,
        JsonElement root,
        HttpStatusCode expectedStatus,
        bool expectedSuccess,
        string? expectedErrorCode)
    {
        Assert.Equal(
            expectedStatus,
            response.StatusCode);

        Assert.Equal(
            expectedSuccess,
            root.GetProperty("success").GetBoolean());

        Assert.Equal(
            (int)expectedStatus,
            root.GetProperty("status").GetInt32());

        Assert.Equal(
            expectedErrorCode,
            root.GetProperty("errorCode").GetString());

        Assert.False(
            string.IsNullOrWhiteSpace(
                root.GetProperty("message").GetString()));

        Assert.Equal(
            GetCorrelationId(response),
            root.GetProperty("traceId").GetString());

        Assert.True(
            root.GetProperty("timestamp")
                .TryGetDateTimeOffset(out _));

        Assert.True(
            root.TryGetProperty("data", out _));

        Assert.True(
            root.TryGetProperty("errors", out _));
    }
}
