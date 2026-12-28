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

public static class ControllerExtensions
{
    public static IServiceCollection AddApplicationControllers(
        this IServiceCollection serviceCollection)
    {
        // --------------------------------------------------
        // CONTROLLERS VE VALIDATION
        // --------------------------------------------------

        serviceCollection.AddControllers(options =>
        {
            var messages = options.ModelBindingMessageProvider;

            messages.SetAttemptedValueIsInvalidAccessor(
                (_, _) => "The supplied value is invalid.");

            messages.SetNonPropertyAttemptedValueIsInvalidAccessor(
                _ => "The supplied value is invalid.");

            messages.SetValueIsInvalidAccessor(
                _ => "The supplied value is invalid.");
        })
        .AddJsonOptions(options =>
        {
            options.AllowInputFormatterExceptionMessages = false;
        });

        return serviceCollection;
    }

    public static IServiceCollection AddApplicationValidation(
        this IServiceCollection serviceCollection)
    {
        serviceCollection.Configure<ApiBehaviorOptions>(options =>
        {
            options.InvalidModelStateResponseFactory = context =>
            {
                var errors = context.ModelState
                    .Where(x => x.Value?.Errors.Count > 0)
                    .SelectMany(x => x.Value!.Errors)
                    .Select(x =>
                        x.Exception is not null ||
                        string.IsNullOrWhiteSpace(x.ErrorMessage)
                            ? "The supplied value is invalid."
                            : x.ErrorMessage)
                    .ToList();

                var response = ResponseFactory.Failure<object>(
                    context.HttpContext,
                    "One or more validation errors occurred.",
                    StatusCodes.Status400BadRequest,
                    "VALIDATION_ERROR",
                    errors
                );

                return new BadRequestObjectResult(response);
            };
        });

        return serviceCollection;
    }
}
