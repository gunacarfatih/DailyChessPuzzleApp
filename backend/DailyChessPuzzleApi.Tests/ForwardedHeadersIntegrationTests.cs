using System.Net;
using DailyChessPuzzleApi.Extensions;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

public sealed class ForwardedHeadersIntegrationTests
{
    private const string TrustedProxy = "172.30.250.2";
    private const string UntrustedProxy = "172.30.250.3";
    private const string ClientIp = "192.0.2.10";

    [Fact]
    public async Task Trusted_proxy_preserves_client_ip()
    {
        await using var app = await CreateAppAsync();

        using var client = app.GetTestClient();

        var result = await SendAsync(
            client, TrustedProxy, ClientIp, "https");

        Assert.Equal($"{ClientIp}|https", result);
    }

    [Fact]
    public async Task Untrusted_proxy_cannot_spoof_client_ip()
    {
        await using var app = await CreateAppAsync();

        using var client = app.GetTestClient();

        var result = await SendAsync(
            client, UntrustedProxy, ClientIp, "https");

        Assert.Equal($"{UntrustedProxy}|http", result);
    }

    [Fact]
    public async Task Missing_forwarded_headers_preserve_connection()
    {
        await using var app = await CreateAppAsync();

        using var client = app.GetTestClient();

        var result = await SendAsync(
            client, TrustedProxy, null, null);

        Assert.Equal($"{TrustedProxy}|http", result);
    }

    [Fact]
    public async Task Forward_limit_accepts_only_one_proxy_hop()
    {
        await using var app = await CreateAppAsync();

        using var client = app.GetTestClient();

        var result = await SendAsync(
            client,
            TrustedProxy,
            "198.51.100.20, 192.0.2.10",
            "https");

        Assert.Equal("192.0.2.10|https", result);
    }

    [Fact]
    public async Task Unconfigured_proxy_is_not_trusted()
    {
        await using var app = await CreateAppAsync(
            configureProxy: false);

        using var client = app.GetTestClient();

        var result = await SendAsync(
            client, TrustedProxy, ClientIp, "https");

        Assert.Equal($"{TrustedProxy}|http", result);
    }

    [Fact]
    public async Task Reverse_proxy_allows_internal_http_health_check()
    {
        await using var app = await CreateAppAsync(
            proxyHandlesHttps: true);

        using var client = app.GetTestClient();

        using var request = new HttpRequestMessage(
            HttpMethod.Get, "/health/ready");

        request.Headers.Add("X-Test-Peer", TrustedProxy);

        using var response = await client.SendAsync(request);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.Equal(
            "Healthy",
            await response.Content.ReadAsStringAsync());
    }

    [Theory]
    [InlineData(false)]
    [InlineData(null)]
    public async Task Https_redirection_is_preserved_when_proxy_does_not_handle_https(
        bool? proxyHandlesHttps)
    {
        await using var app = await CreateAppAsync(
            proxyHandlesHttps: proxyHandlesHttps);

        using var client = app.GetTestClient();

        using var request = new HttpRequestMessage(
            HttpMethod.Get, "/test");

        request.Headers.Add("X-Test-Peer", TrustedProxy);

        using var response = await client.SendAsync(request);

        Assert.Equal(
            HttpStatusCode.TemporaryRedirect,
            response.StatusCode);

        Assert.NotNull(response.Headers.Location);
        Assert.Equal("https", response.Headers.Location!.Scheme);
    }

    private static async Task<WebApplication> CreateAppAsync(
        bool configureProxy = true, bool? proxyHandlesHttps = true)
    {
        var builder = WebApplication.CreateBuilder(
            new WebApplicationOptions
            {
                EnvironmentName = "Testing"
            });

        builder.WebHost.UseTestServer();

        if (configureProxy)
        {
            builder.Configuration.AddInMemoryCollection(
                new Dictionary<string, string?>
                {
                    ["ForwardedHeaders:KnownProxies:0"] =
                        TrustedProxy
                });
        }

        if (proxyHandlesHttps.HasValue)
        {
            builder.Configuration.AddInMemoryCollection(
                new Dictionary<string, string?>
                {
                    ["ReverseProxy:HandlesHttps"] =
                        proxyHandlesHttps.Value.ToString()
                });
        }

        builder.Services.AddHttpsRedirection(options =>
        {
            options.HttpsPort = 443;
        });

        builder.Services.AddAuthentication();
        builder.Services.AddAuthorization();
        builder.Services.AddApplicationRateLimiting();

        var app = builder.Build();

        // Simulate the immediate TCP peer in TestServer.
        app.Use(async (context, next) =>
        {
            context.Connection.RemoteIpAddress =
                IPAddress.Parse(
                    context.Request.Headers["X-Test-Peer"]
                        .ToString());

            await next(context);
        });

        app.UseApplicationMiddleware(builder.Configuration);

        app.MapGet("/test", (HttpContext context) =>
            Results.Text(
                $"{context.Connection.RemoteIpAddress}|" +
                $"{context.Request.Scheme}"));

        app.MapGet("/health/ready", () => Results.Text("Healthy"));

        await app.StartAsync();

        return app;
    }

    private static async Task<string> SendAsync(
        HttpClient client,
        string peerIp,
        string? forwardedFor,
        string? forwardedProto)
    {
        using var request =
            new HttpRequestMessage(HttpMethod.Get, "/test");

        request.Headers.Add("X-Test-Peer", peerIp);

        if (forwardedFor is not null)
        {
            request.Headers.Add(
                "X-Forwarded-For", forwardedFor);
        }

        if (forwardedProto is not null)
        {
            request.Headers.Add(
                "X-Forwarded-Proto", forwardedProto);
        }

        using var response = await client.SendAsync(request);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);

        return await response.Content.ReadAsStringAsync();
    }
}