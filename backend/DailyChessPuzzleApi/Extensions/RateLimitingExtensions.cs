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

public static class RateLimitingExtensions
{
    public static IServiceCollection AddApplicationRateLimiting(
        this IServiceCollection serviceCollection)
    {
        serviceCollection.AddRateLimiter(options =>
        {
            options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
            options.OnRejected = async (context, cancellationToken) =>
            {
                var response = context.HttpContext.Response;
                response.StatusCode = StatusCodes.Status429TooManyRequests;

                await response.WriteAsJsonAsync(
                    ResponseFactory.Failure<object>(
                        context.HttpContext,
                        "Too many requests. Please try again later.",
                        StatusCodes.Status429TooManyRequests,
                        "RATE_LIMIT_EXCEEDED"),
                    cancellationToken);
            };

            AddIpPolicy(
                options,
                "auth-register",
                permitLimit: 5,
                window: TimeSpan.FromMinutes(1));

            AddIpPolicy(
                options,
                "auth-login",
                permitLimit: 10,
                window: TimeSpan.FromMinutes(1));

            AddIpPolicy(
                options,
                "auth-refresh",
                permitLimit: 30,
                window: TimeSpan.FromMinutes(1));

            AddIpPolicy(
                options,
                "auth-verification",
                permitLimit: 10,
                window: TimeSpan.FromMinutes(1));

            AddIpPolicy(
                options,
                "auth-google",
                permitLimit: 10,
                window: TimeSpan.FromMinutes(1));

            AddIpPolicy(
                options,
                "auth-sensitive",
                permitLimit: 10,
                window: TimeSpan.FromMinutes(1));
            options.AddPolicy("auth-account-delete-code", context =>
            RateLimitPartition.GetFixedWindowLimiter(
                context.User.FindFirstValue(ClaimTypes.NameIdentifier)
                    ?? context.Connection.RemoteIpAddress?.ToString()
                    ?? "unknown",
                _ => new FixedWindowRateLimiterOptions
                {
                    PermitLimit = 5,
                    Window = TimeSpan.FromMinutes(5),
                    QueueLimit = 0,
                    AutoReplenishment = true
                }));

            options.AddPolicy("auth-account-delete", context =>
                RateLimitPartition.GetFixedWindowLimiter(
                    context.User.FindFirstValue(ClaimTypes.NameIdentifier)
                        ?? context.Connection.RemoteIpAddress?.ToString()
                        ?? "unknown",
                    _ => new FixedWindowRateLimiterOptions
                    {
                        PermitLimit = 5,
                        Window = TimeSpan.FromMinutes(5),
                        QueueLimit = 0,
                        AutoReplenishment = true
                    }));
            AddUserOrIpPolicy(options, "puzzle-write", permitLimit: 60, window: TimeSpan.FromMinutes(1));
            AddUserOrIpPolicy(options, "puzzle-move", permitLimit: 30, window: TimeSpan.FromMinutes(1));
            AddUserOrIpPolicy(options, "puzzle-read", permitLimit: 60, window: TimeSpan.FromMinutes(1));
            AddUserOrIpPolicy(options, "leaderboard", permitLimit: 30, window: TimeSpan.FromMinutes(1));

            AddUserOrIpPolicy(options, "profile", permitLimit: 60, window: TimeSpan.FromMinutes(1));
        });

        return serviceCollection;
    }

    private static void AddUserOrIpPolicy(
        RateLimiterOptions options,
        string name,
        int permitLimit,
        TimeSpan window)
    {
        options.AddPolicy(name, context =>
        {
            var userId = context.User.FindFirstValue(ClaimTypes.NameIdentifier);

            var key = context.User.Identity?.IsAuthenticated == true &&
                      int.TryParse(userId, out var id) && id > 0
                ? $"user:{id}"
                : $"ip:{context.Connection.RemoteIpAddress?.ToString() ?? "unknown"}";

            return RateLimitPartition.GetFixedWindowLimiter(
                key,
                _ => new FixedWindowRateLimiterOptions
                {
                    PermitLimit = permitLimit,
                    Window = window,
                    QueueLimit = 0,
                    AutoReplenishment = true
                });
        });
    }

    private static void AddIpPolicy(
        RateLimiterOptions options,
        string name,
        int permitLimit,
        TimeSpan window)
    {
        options.AddPolicy(name, context =>
        {
            var key = context.Connection.RemoteIpAddress?.ToString() ?? "unknown";
            return RateLimitPartition.GetFixedWindowLimiter(
                key,
                _ => new FixedWindowRateLimiterOptions
                {
                    PermitLimit = permitLimit,
                    Window = window,
                    QueueLimit = 0,
                    AutoReplenishment = true
                });
        });
    }
}
