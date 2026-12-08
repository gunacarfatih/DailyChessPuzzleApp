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

public static class ScoringExtensions
{
    public static IServiceCollection AddApplicationScoring(
        this IServiceCollection serviceCollection,
        IConfiguration configuration)
    {
        // --------------------------------------------------
        // PUANLAMA
        // --------------------------------------------------

        serviceCollection.AddSingleton<
            IValidateOptions<ScoringSettings>,
            ScoringSettingsValidator>();

        serviceCollection.AddOptions<ScoringSettings>()
            .Bind(configuration.GetRequiredSection(
                ScoringSettings.SectionName))
            .ValidateOnStart();

        serviceCollection.AddSingleton<IScoringService, ScoringService>();

        return serviceCollection;
    }
}
