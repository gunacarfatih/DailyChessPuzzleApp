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

        serviceCollection.AddSingleton<
            DailyChessPuzzleApi.Services.Rush.RushRules>(
            services => new DailyChessPuzzleApi.Services.Rush.RushRules(
                services.GetRequiredService<IOptions<RushSettings>>().Value));

        serviceCollection.AddScoped<
            DailyChessPuzzleApi.Services.Rush.IRushPuzzleSelector,
            DailyChessPuzzleApi.Services.Rush.RushPuzzleSelector>();

        serviceCollection.AddSingleton<
            DailyChessPuzzleApi.Services.Rush.RushLeaderboardOutboxSignal>();

        serviceCollection.AddScoped<
            DailyChessPuzzleApi.Services.Rush.RushResultFinalizer>();

        serviceCollection.AddScoped<
            DailyChessPuzzleApi.Services.Rush.IRushService,
            DailyChessPuzzleApi.Services.Rush.RushService>();

        serviceCollection.AddHostedService<
            DailyChessPuzzleApi.Services.Rush.RushRecoveryService>();

        serviceCollection.AddScoped<
            DailyChessPuzzleApi.Services.Rush.RushLeaderboardService>();

        serviceCollection.AddScoped<
            DailyChessPuzzleApi.Services.Rush.RushStatisticsService>();

        serviceCollection.AddSingleton<
            DailyChessPuzzleApi.Services.Rush.RushLeaderboardPublisher>();

        serviceCollection.AddSingleton<
            DailyChessPuzzleApi.Services.Rush.RushLeaderboardCache>();

        serviceCollection.AddHostedService<
            DailyChessPuzzleApi.Services.Rush.RushLeaderboardOutboxWorker>();

        serviceCollection.AddSingleton<
            DailyChessPuzzleApi.Services.Practice.PracticeRules>();

        serviceCollection.AddScoped<
            DailyChessPuzzleApi.Services.Practice.IPracticePuzzleSelector,
            DailyChessPuzzleApi.Services.Practice.PracticePuzzleSelector>();
        serviceCollection.AddSingleton<
            DailyChessPuzzleApi.Services.Practice.PracticeGameEngine>();

        serviceCollection.AddScoped<
            DailyChessPuzzleApi.Services.Practice.PracticeAttemptWriter>();

        serviceCollection.AddScoped<
            DailyChessPuzzleApi.Services.Practice.PracticeStatisticsService>();

        serviceCollection.AddHostedService<
            DailyChessPuzzleApi.Services.Practice.PracticeRecoveryService>();

        serviceCollection.AddScoped<
            DailyChessPuzzleApi.Services.Practice.IPracticeService,
            DailyChessPuzzleApi.Services.Practice.PracticeService>();

        serviceCollection.AddScoped<
            DailyChessPuzzleApi.Services.Practice.PracticeThemeStatisticsService>();

        serviceCollection.AddScoped<
            DailyChessPuzzleApi.Services.Practice.PracticeHistoryService>();

        serviceCollection.AddScoped<
            DailyChessPuzzleApi.Services.Practice.PracticeThemeInsightsService>();

        serviceCollection.AddScoped<
            DailyChessPuzzleApi.Services.Practice.PracticeAvailabilityFilter>();

        return serviceCollection;
    }
}
