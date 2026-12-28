using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Responses;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Middlewares;

public class GlobalExceptionMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<GlobalExceptionMiddleware> _logger;

    public GlobalExceptionMiddleware(
        RequestDelegate next,
        ILogger<GlobalExceptionMiddleware> logger)
    {
        _next = next;
        _logger = logger;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        context.Response.OnStarting(() =>
        {
            if (context.Response.StatusCode >= 400)
            {
                context.Response.Headers["Cache-Control"] = "no-store";
            }

            return Task.CompletedTask;
        });

        try
        {
            await _next(context);
        }
        catch (Exception exception)
        {
            if (context.RequestAborted.IsCancellationRequested &&
                exception is OperationCanceledException or IOException)
            {
                AbortCancelledRequest(context);
                return;
            }

            if (context.Response.HasStarted)
            {
                throw;
            }

            var error = ResolveException(context, exception);

            LogException(context, exception, error);

            await WriteFailureAsync(context, error);
        }
    }

    private static ErrorDetails ResolveException(
        HttpContext context,
        Exception exception)
    {
        return exception switch
        {
            AppException appException => new ErrorDetails(
                appException.StatusCode,
                appException.ErrorCode,
                "The request could not be completed."),

            BadHttpRequestException badRequest => new ErrorDetails(
                badRequest.StatusCode,
                "BAD_REQUEST",
                "The HTTP request is invalid."),

            UnauthorizedAccessException => new ErrorDetails(
                StatusCodes.Status401Unauthorized,
                "UNAUTHORIZED",
                "Authentication is required or invalid."),

            KeyNotFoundException => new ErrorDetails(
                StatusCodes.Status404NotFound,
                "RESOURCE_NOT_FOUND",
                "The requested resource was not found."),

            ArgumentException => new ErrorDetails(
                StatusCodes.Status400BadRequest,
                "BAD_REQUEST",
                "The request is invalid."),

            _ when context.Request.Path.StartsWithSegments("/api/puzzle")
                && exception is RedisException or RedisTimeoutException
                => new ErrorDetails(
                    StatusCodes.Status503ServiceUnavailable,
                    "GAME_SESSION_UNAVAILABLE",
                    "The request could not be completed."),

            _ => new ErrorDetails(
                StatusCodes.Status500InternalServerError,
                "INTERNAL_SERVER_ERROR",
                "An unexpected error occurred.")
        };
    }

    private void LogException(
        HttpContext context,
        Exception exception,
        ErrorDetails error)
    {
        var correlationId =
            CorrelationIdMiddleware.GetCorrelationId(context);

        if (error.StatusCode >= 500)
        {
            var level = error.StatusCode ==
                StatusCodes.Status503ServiceUnavailable
                ? LogLevel.Warning
                : LogLevel.Error;

            _logger.Log(
                level,
                exception,
                "Request failed. ErrorCode: {ErrorCode}, Method: {Method}, Path: {Path}, StatusCode: {StatusCode}, TraceId: {TraceId}",
                error.ErrorCode,
                context.Request.Method,
                context.Request.Path,
                error.StatusCode,
                correlationId);

            return;
        }

        // Expected client errors do not require exception stack traces.
        _logger.LogInformation(
            "Request rejected. ErrorCode: {ErrorCode}, Method: {Method}, Path: {Path}, StatusCode: {StatusCode}, TraceId: {TraceId}",
            error.ErrorCode,
            context.Request.Method,
            context.Request.Path,
            error.StatusCode,
            correlationId);
    }

    private async Task WriteFailureAsync(
        HttpContext context,
        ErrorDetails error)
    {
        if (context.RequestAborted.IsCancellationRequested)
        {
            AbortCancelledRequest(context);
            return;
        }

        context.Response.Clear();
        context.Response.StatusCode = error.StatusCode;
        context.Response.ContentType = "application/json";

        var response = ResponseFactory.Failure<object>(
            context,
            error.Message,
            error.StatusCode,
            error.ErrorCode);

        try
        {
            await context.Response.WriteAsJsonAsync(
                response,
                cancellationToken: context.RequestAborted);
        }
        catch (OperationCanceledException)
            when (context.RequestAborted.IsCancellationRequested)
        {
            AbortCancelledRequest(context);
        }
        catch (IOException)
            when (context.RequestAborted.IsCancellationRequested)
        {
            AbortCancelledRequest(context);
        }
    }

    private void AbortCancelledRequest(HttpContext context)
    {
        _logger.LogInformation(
            "HTTP request cancelled by client. Method: {Method}, Path: {Path}, TraceId: {TraceId}",
            context.Request.Method,
            context.Request.Path,
            CorrelationIdMiddleware.GetCorrelationId(context));

        context.Abort();
    }

    private readonly record struct ErrorDetails(
        int StatusCode,
        string ErrorCode,
        string Message);
}
