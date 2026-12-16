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

public static class ApplicationSettingsExtensions
{
    public static IServiceCollection AddApplicationSettings(
        this IServiceCollection serviceCollection,
        IConfiguration configuration)
    {
        // --------------------------------------------------
        // LEADERBOARD AYARLARI
        // --------------------------------------------------

        serviceCollection.Configure<LeaderboardSettings>(
            configuration.GetSection("LeaderboardSettings"));

        // --------------------------------------------------
        // PUBLIC ID AYARLARI
        // --------------------------------------------------

        var publicIdSettings = configuration
            .GetSection("PublicIdSettings")
            .Get<PublicIdSettings>()
            ?? throw new InvalidOperationException(
                "PublicIdSettings yapılandırması bulunamadı.");

        if (string.IsNullOrWhiteSpace(publicIdSettings.Secret) ||
            Encoding.UTF8.GetByteCount(publicIdSettings.Secret) < 32)
        {
            throw new InvalidOperationException(
                "PublicId Secret en az 32 byte uzunluğunda olmalıdır.");
        }

        serviceCollection.Configure<PublicIdSettings>(
            configuration.GetSection("PublicIdSettings"));

        serviceCollection.AddOptions<RushSettings>()
            .Bind(configuration.GetSection(RushSettings.SectionName))
            .Validate(x =>
                x.AllowedDurationSeconds != null &&
                x.AllowedDurationSeconds.Length > 0 &&
                x.AllowedDurationSeconds.All(s => s > 0) &&
                x.MaximumWrongMoves > 0 &&
                x.MaximumWrongMovesFiveMinutes > 0 &&
                x.InitialRating >= 0 &&
                x.MaximumRating > x.InitialRating &&
                x.RatingStep > 0 &&
                x.SolvesPerLevel > 0 &&
                (x.MaximumRating - x.InitialRating)
                    % x.RatingStep == 0,
                "Invalid Rush settings.")
            .ValidateOnStart();

        serviceCollection.AddOptions<PracticeSettings>()
            .Bind(configuration.GetSection(
                PracticeSettings.SectionName))
            .Validate(x =>
                x.SessionIdleTtlHours > 0 &&
                x.CompletedSessionTtlHours > 0 &&
                x.CompletedSessionTtlHours <= x.SessionIdleTtlHours &&
                x.MaximumSelectedThemes > 0 &&
                x.MaximumThemeLength > 0,
                "Invalid Practice settings.")
            .ValidateOnStart();
        return serviceCollection;
    }
}
