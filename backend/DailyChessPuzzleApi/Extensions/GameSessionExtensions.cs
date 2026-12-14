using DailyChessPuzzleApi.Services.Security;
using System.Security.Claims;
using System.Text;
using System.Threading.RateLimiting;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.HealthChecks;
using DailyChessPuzzleApi.Hubs;
using DailyChessPuzzleApi.Middlewares;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Responses;
using DailyChessPuzzleApi.Services;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Settings;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.HttpOverrides;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Diagnostics.HealthChecks;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi;
using Serilog;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Extensions;

public static class GameSessionExtensions
{
    public static IServiceCollection AddApplicationGameSessions(
        this IServiceCollection serviceCollection,
        IConfiguration configuration)
    {
        // --------------------------------------------------
        // BULMACA CACHE VE OYUN OTURUMLARI
        // --------------------------------------------------

        serviceCollection
            .AddOptions<PuzzleCacheSettings>()
            .Bind(configuration.GetSection(
                PuzzleCacheSettings.SectionName))
            .Validate(
                settings =>
                    settings.MaxEntries > 0 &&
                    settings.SlidingExpirationMinutes > 0 &&
                    settings.AbsoluteExpirationMinutes >=
                        settings.SlidingExpirationMinutes,
                "Invalid puzzle cache settings.")
            .ValidateOnStart();

        serviceCollection
            .AddOptions<GameSessionSettings>()
            .BindConfiguration(GameSessionSettings.SectionName)
            .Validate(
                settings =>
                    !string.IsNullOrWhiteSpace(settings.KeyPrefix) &&
                    !settings.KeyPrefix.Contains('{') &&
                    !settings.KeyPrefix.Contains('}') &&
                    settings.DailySessionTtlHours > 0 &&
                    settings.BonusSessionTtlHours > 0 &&
                    settings.FinalizedSessionTtlHours > 0 &&
                    settings.MaxOperationsPerSession > 0 &&
                    settings.MaxOperationResponseBytes > 0,
                "Invalid game session settings.")
            .ValidateOnStart();

        serviceCollection.AddSingleton<
            IGameSessionStore,
            RedisGameSessionStore>();

        serviceCollection.AddSingleton<
            IPuzzleCacheService,
            PuzzleCacheService>();

        serviceCollection.AddSingleton<PuzzleMoveValidator>();

        serviceCollection.AddSingleton<
            DailyChessPuzzleApi.Services.Rush.IRushSessionStore,
            DailyChessPuzzleApi.Services.Rush.RedisRushSessionStore>();

        serviceCollection.AddSingleton<
            DailyChessPuzzleApi.Services.Practice.IPracticeSessionStore,
            DailyChessPuzzleApi.Services.Practice.RedisPracticeSessionStore>();
        serviceCollection.AddSingleton<
            DailyChessPuzzleApi.Services.Practice.IPracticeAttemptRecovery,
            DailyChessPuzzleApi.Services.Practice.RedisPracticeAttemptRecovery>();

        return serviceCollection;
    }
}
