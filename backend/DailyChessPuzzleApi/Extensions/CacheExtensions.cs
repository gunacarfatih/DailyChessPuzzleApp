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

public static class CacheExtensions
{
    public static IServiceCollection AddApplicationCache(
        this IServiceCollection serviceCollection,
        IConfiguration configuration,
        out string validatedRedisConnectionString)
    {
        // --------------------------------------------------
        // CACHE
        // --------------------------------------------------

        var redisConnectionString = configuration
            .GetConnectionString("Redis");

        if (string.IsNullOrWhiteSpace(redisConnectionString))
        {
            throw new InvalidOperationException(
                "Redis connection string bulunamadı.");
        }

        serviceCollection.AddSingleton<IConnectionMultiplexer>(_ =>
        {
            var redisOptions = ConfigurationOptions.Parse(redisConnectionString);

            // Redis kapalı olsa bile uygulamanın açılmasına izin ver.
            redisOptions.AbortOnConnectFail = false;

            return ConnectionMultiplexer.Connect(redisOptions);
        });

        serviceCollection.AddSingleton<
            ILeaderboardCacheService,
            LeaderboardCacheService>();

        serviceCollection.AddMemoryCache();
        serviceCollection.AddSingleton(TimeProvider.System);
        serviceCollection.AddSingleton<TokenVersionValidator>();
        validatedRedisConnectionString = redisConnectionString;
        return serviceCollection;
    }
}
