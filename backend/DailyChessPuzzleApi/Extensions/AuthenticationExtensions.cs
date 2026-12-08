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

public static class AuthenticationExtensions
{
    public static IServiceCollection AddApplicationAuthentication(
        this IServiceCollection serviceCollection,
        IConfiguration configuration,
        out JwtSettings validatedJwtSettings)
    {
        // --------------------------------------------------
        // JWT AYARLARI
        // --------------------------------------------------

        var jwtSettings = configuration
            .GetSection("JwtSettings")
            .Get<JwtSettings>()
            ?? throw new InvalidOperationException(
                "JwtSettings yapılandırması bulunamadı.");

        if (string.IsNullOrWhiteSpace(jwtSettings.Secret) ||
            Encoding.UTF8.GetByteCount(jwtSettings.Secret) < 32)
        {
            throw new InvalidOperationException(
                "JWT Secret en az 32 byte uzunluğunda olmalıdır.");
        }

        if (string.IsNullOrWhiteSpace(jwtSettings.Issuer) ||
            string.IsNullOrWhiteSpace(jwtSettings.Audience) ||
            jwtSettings.ExpirationMinutes <= 0)
        {
            throw new InvalidOperationException(
                "JWT yapılandırmasındaki Issuer, Audience ve ExpirationMinutes değerlerini kontrol edin.");
        }

        serviceCollection.Configure<JwtSettings>(
            configuration.GetSection("JwtSettings"));

        serviceCollection
            .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
            .AddJwtBearer(options =>
            {
                options.TokenValidationParameters = new TokenValidationParameters
                {
                    ValidateIssuer = true,
                    ValidIssuer = jwtSettings.Issuer,

                    ValidateAudience = true,
                    ValidAudience = jwtSettings.Audience,

                    ValidateLifetime = true,

                    ValidateIssuerSigningKey = true,
                    IssuerSigningKey = new SymmetricSecurityKey(
                        Encoding.UTF8.GetBytes(jwtSettings.Secret)),

                    ClockSkew = TimeSpan.FromSeconds(30)
                };

                // SignalR WebSocket bağlantılarında token query string üzerinden gelebilir.
                options.IncludeErrorDetails = false;
                options.Events = new JwtBearerEvents
                {
                    OnMessageReceived = context =>
                    {
                        var accessToken =
                            context.Request.Query["access_token"];

                        var path = context.HttpContext.Request.Path;

                        if (!string.IsNullOrEmpty(accessToken) &&
                            path.StartsWithSegments("/hubs/leaderboard"))
                        {
                            context.Token = accessToken;
                        }

                        return Task.CompletedTask;
                    },

                    OnTokenValidated = async context =>
                    {
                        var userIdValue = context.Principal?
                            .FindFirst(ClaimTypes.NameIdentifier)?
                            .Value;

                        var tokenVersionValue = context.Principal?
                            .FindFirst("token_version")?
                            .Value;

                        if (!int.TryParse(userIdValue, out var userId) || userId <= 0 ||
                            !int.TryParse(
                                tokenVersionValue,
                                out var tokenVersion) || tokenVersion < 0)
                        {
                            context.Fail("INVALID_TOKEN_CLAIMS");
                            return;
                        }

                        var dbContext = context.HttpContext
                            .RequestServices
                            .GetRequiredService<ApplicationDbContext>();

                        var validator = context.HttpContext.RequestServices.GetRequiredService<TokenVersionValidator>();
                        if (!await validator.IsCurrentAsync(
                            dbContext, userId, tokenVersion, context.HttpContext.RequestAborted))
                        {
                            context.Fail("TOKEN_REVOKED");
                        }
                    },

                    OnChallenge = async context =>
                    {
                        context.HandleResponse();
                        var response = context.Response;
                        response.StatusCode = StatusCodes.Status401Unauthorized;
                        response.Headers["WWW-Authenticate"] = "Bearer";

                        await response.WriteAsJsonAsync(
                            ResponseFactory.Failure<object>(
                                context.HttpContext,
                                "Authentication is required or invalid.",
                                StatusCodes.Status401Unauthorized,
                                "INVALID_ACCESS_TOKEN"),
                            context.HttpContext.RequestAborted);
                    },

                    OnForbidden = async context =>
                    {
                        context.Response.StatusCode = StatusCodes.Status403Forbidden;

                        await context.Response.WriteAsJsonAsync(
                            ResponseFactory.Failure<object>(
                                context.HttpContext,
                                "Access is forbidden.",
                                StatusCodes.Status403Forbidden,
                                "FORBIDDEN"),
                            context.HttpContext.RequestAborted);
                    }
                };
            });

        serviceCollection.AddAuthorization();
        validatedJwtSettings = jwtSettings;
        return serviceCollection;
    }
}
