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

                if (context.Lease.TryGetMetadata(
                        MetadataName.RetryAfter,
                        out var retryAfter))
                {
                    var seconds = Math.Max(
                        1,
                        Math.Ceiling(retryAfter.TotalSeconds));

                    response.Headers["Retry-After"] =
                        seconds.ToString(
                            System.Globalization.CultureInfo.InvariantCulture);
                }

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
            AddUserOrIpPolicy(
                options,
                "auth-account-delete-code",
                permitLimit: 5,
                window: TimeSpan.FromMinutes(5));

            AddUserOrIpPolicy(
                options,
                "auth-account-delete",
                permitLimit: 5,
                window: TimeSpan.FromMinutes(5));

            AddUserOrIpPolicy(options, "puzzle-write", permitLimit: 60, window: TimeSpan.FromMinutes(1));
            AddUserOrIpPolicy(options, "puzzle-move", permitLimit: 30, window: TimeSpan.FromMinutes(1));
            AddUserOrIpPolicy(options, "rush-move", permitLimit: 120, window: TimeSpan.FromMinutes(1));
            AddUserOrIpPolicy(options, "practice-action", permitLimit: 60, window: TimeSpan.FromMinutes(1));
            AddUserOrIpPolicy(options, "puzzle-read", permitLimit: 60, window: TimeSpan.FromMinutes(1));
            AddUserOrIpPolicy(options, "leaderboard", permitLimit: 30, window: TimeSpan.FromMinutes(1));

            AddUserOrIpPolicy(options, "profile", permitLimit: 60, window: TimeSpan.FromMinutes(1));
        });

        return serviceCollection;
    }

    internal static void AddUserOrIpPolicy(
        RateLimiterOptions options,
        string name,
        int permitLimit,
        TimeSpan window)
    {
        options.AddPolicy(name, context =>
            CreateFixedWindow(
                GetUserOrIpKey(context),
                permitLimit,
                window));
    }

    private static void AddIpPolicy(
        RateLimiterOptions options,
        string name,
        int permitLimit,
        TimeSpan window)
    {
        options.AddPolicy(name, context =>
            CreateFixedWindow(
                GetIpKey(context),
                permitLimit,
                window));
    }

    internal static string GetUserOrIpKey(HttpContext context)
    {
        var claim = context.User.FindFirstValue(
            ClaimTypes.NameIdentifier)
            ?? context.User.FindFirstValue("sub");

        if (context.User.Identity?.IsAuthenticated == true &&
            int.TryParse(
                claim,
                System.Globalization.NumberStyles.None,
                System.Globalization.CultureInfo.InvariantCulture,
                out var userId) &&
            userId > 0)
        {
            return $"user:{userId}";
        }

        return GetIpKey(context);
    }

    internal static string GetIpKey(HttpContext context)
    {
        var address = context.Connection.RemoteIpAddress;

        if (address?.IsIPv4MappedToIPv6 == true)
        {
            address = address.MapToIPv4();
        }

        return $"ip:{address?.ToString() ?? "unknown"}";
    }

    private static RateLimitPartition<string> CreateFixedWindow(
        string key,
        int permitLimit,
        TimeSpan window)
    {
        return RateLimitPartition.GetFixedWindowLimiter(
            key,
            _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = permitLimit,
                Window = window,
                QueueLimit = 0,
                AutoReplenishment = true
            });
    }
}
