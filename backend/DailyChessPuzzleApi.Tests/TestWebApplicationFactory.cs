using System.Collections.Concurrent;
using System.Text;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Services.Games;
using Npgsql;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.AspNetCore.SignalR.StackExchangeRedis;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Hosting;
using Microsoft.IdentityModel.Tokens;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Tests;

internal sealed class TestWebApplicationFactory
    : WebApplicationFactory<Program>
{
    internal static readonly string JwtSecret =
        new string('s', 64);

    internal const string JwtIssuer =
        "DailyChessPuzzleApi.Tests";

    internal const string JwtAudience =
        "DailyChessPuzzleClient.Tests";

    private const string DisabledRedisConnectionString =
        "127.0.0.1:1,abortConnect=false,connectTimeout=500,connectRetry=0,syncTimeout=500,asyncTimeout=500";

    private readonly TestEmailSender _emailSender = new();

    public string GetVerificationCode(string email)
    {
        return _emailSender.GetVerificationCode(email);
    }

    private readonly string _connectionString;
    private readonly string _redisConnectionString;
    private readonly IInterceptor[] _interceptors;
    private readonly bool _useDisabledRedis;

    private readonly string _signalRChannelPrefix =
        $"DailyChessPuzzle.Tests:{Guid.NewGuid():N}";

    public TestWebApplicationFactory(
        PostgresTestDatabase database,
        params IInterceptor[] interceptors)
        : this(
            database,
            DisabledRedisConnectionString,
            interceptors)
    {
        _useDisabledRedis = true;
    }

    public TestWebApplicationFactory(
        PostgresTestDatabase database,
        string redisConnectionString,
        params IInterceptor[] interceptors)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(
            redisConnectionString);

        _connectionString = database.ConnectionString;
        _redisConnectionString = redisConnectionString;
        _interceptors = interceptors;
    }

    protected override void ConfigureWebHost(
        IWebHostBuilder builder)
    {
        builder.UseEnvironment("Development");

        builder.ConfigureAppConfiguration(
            (_, configuration) =>
                configuration.AddInMemoryCollection(
                    new Dictionary<string, string?>
                    {
                        ["ConnectionStrings:DefaultConnection"] =
                            _connectionString,

                        ["ConnectionStrings:Redis"] =
                            _redisConnectionString,

                        ["OtpSettings:Secret"] = Convert.ToBase64String(
                            System.Text.Encoding.UTF8.GetBytes(
                                new string('o', 32))),
                        ["JwtSettings:Secret"] =
                            JwtSecret,

                        ["JwtSettings:Issuer"] =
                            JwtIssuer,

                        ["JwtSettings:Audience"] =
                            JwtAudience,

                        ["JwtSettings:ExpirationMinutes"] =
                            "60",

                        ["PublicIdSettings:Secret"] =
                            new string('p', 64),

                        ["Logging:Directory"] =
                            string.Empty
                    }));

        builder.ConfigureTestServices(services =>
        {
            services.RemoveAll<IHostedService>();

            services.RemoveAll<IGameSessionStore>();

            services.AddSingleton(_ =>
                TestGameSessionStore.Create(
                    new NpgsqlConnectionStringBuilder(
                        _connectionString).SearchPath!));

            // -------------------------------------------------
            // DISABLED REDIS: FAIL FAST
            // -------------------------------------------------

            if (_useDisabledRedis)
            {
                services.RemoveAll<IConnectionMultiplexer>();

                services.AddSingleton<IConnectionMultiplexer>(_ =>
                {
                    var options = ConfigurationOptions.Parse(
                        _redisConnectionString);

                    options.AbortOnConnectFail = false;
                    options.ConnectRetry = 0;
                    options.ConnectTimeout = 500;
                    options.SyncTimeout = 500;
                    options.AsyncTimeout = 500;

                    options.BacklogPolicy =
                        BacklogPolicy.FailFast;

                    return ConnectionMultiplexer.Connect(options);
                });
            }

            // -------------------------------------------------
            // SIGNALR REDIS
            // -------------------------------------------------

            services.PostConfigure<RedisOptions>(options =>
            {
                // Use the Redis connection supplied to the test
                // factory instead of the application default.
                options.Configuration =
                    ConfigurationOptions.Parse(
                        _redisConnectionString);

                options.Configuration.ChannelPrefix =
                    RedisChannel.Literal(
                        _signalRChannelPrefix);

                if (_useDisabledRedis)
                {
                    options.Configuration.AbortOnConnectFail =
                        false;

                    options.Configuration.ConnectRetry = 0;
                    options.Configuration.ConnectTimeout = 500;
                    options.Configuration.SyncTimeout = 5000;
                    options.Configuration.AsyncTimeout = 5000;

                    options.Configuration.BacklogPolicy =
                        BacklogPolicy.FailFast;
                }
            });

            // -------------------------------------------------
            // EMAIL
            // -------------------------------------------------

            services.RemoveAll<IEmailSender>();

            services.AddSingleton<IEmailSender>(_emailSender);

            // -------------------------------------------------
            // EF CORE INTERCEPTORS
            // -------------------------------------------------

            if (_interceptors.Length > 0)
            {
                services.ConfigureDbContext<ApplicationDbContext>(
                    options =>
                        options.AddInterceptors(_interceptors));
            }

            // -------------------------------------------------
            // JWT
            // -------------------------------------------------

            services.PostConfigure<JwtBearerOptions>(
                JwtBearerDefaults.AuthenticationScheme,
                options =>
                {
                    var parameters =
                        options.TokenValidationParameters;

                    parameters.IssuerSigningKey =
                        new SymmetricSecurityKey(
                            Encoding.UTF8.GetBytes(JwtSecret));

                    parameters.ValidIssuer = JwtIssuer;
                    parameters.ValidAudience = JwtAudience;
                });
        });
    }

    private sealed class TestEmailSender : IEmailSender
    {
        private readonly ConcurrentDictionary<string, string>
            _verificationCodes = new(
                StringComparer.OrdinalIgnoreCase);

        public string GetVerificationCode(string email)
        {
            if (_verificationCodes.TryGetValue(
                    email.Trim(), out var code))
            {
                return code;
            }

            throw new InvalidOperationException(
                "No verification code was sent for this email.");
        }

        public void EnsureConfigured()
        {
        }

        public Task SendVerificationCodeAsync(
            string email,
            string code,
            CancellationToken cancellationToken)
        {
            cancellationToken.ThrowIfCancellationRequested();

            _verificationCodes[email.Trim()] = code;

            return Task.CompletedTask;
        }

        public Task SendPasswordResetCodeAsync(
            string email,
            string code,
            CancellationToken cancellationToken)
        {
            cancellationToken.ThrowIfCancellationRequested();

            return Task.CompletedTask;
        }

        public Task SendAccountDeletionCodeAsync(
            string email,
            string code,
            CancellationToken cancellationToken)
        {
            cancellationToken.ThrowIfCancellationRequested();

            return Task.CompletedTask;
        }
    }
}
