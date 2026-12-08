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

public static class ApplicationServiceExtensions
{
    public static IServiceCollection AddApplicationServices(
        this IServiceCollection serviceCollection)
    {
        // --------------------------------------------------
        // APPLICATION SERVICES
        // --------------------------------------------------

        serviceCollection.AddScoped<PuzzleService>();
        serviceCollection.AddScoped<IPuzzleService>(services => services.GetRequiredService<PuzzleService>());
        serviceCollection.AddHostedService<GameSessionRecoveryService>();

        serviceCollection.AddScoped<ILeaderboardService, LeaderboardService>();
        serviceCollection.AddSingleton<
            ILeaderboardPublisher,
            LeaderboardPublisher>();

        // PublicId üretim servisi.
        serviceCollection.AddSingleton<IPublicIdService, PublicIdService>();

        serviceCollection.AddScoped<
            ILeaderboardOutboxService,
            LeaderboardOutboxService>();

        serviceCollection.AddScoped<IDailyPuzzleService, DailyPuzzleService>();

        return serviceCollection;
    }
}
