using System.Net;
using System.Runtime.ExceptionServices;
using DailyChessPuzzleApi.Responses;
using DailyChessPuzzleApi.Exceptions;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Middlewares
{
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

        // HTTP isteği boyunca oluşabilecek hataları yakalar.
        public async Task InvokeAsync(HttpContext context)
        {
            try
            {
                await _next(context);
            }
            catch (OperationCanceledException) when (
                context.RequestAborted.IsCancellationRequested)
            {
                _logger.LogInformation(
                    "HTTP request cancelled by client. Method: {Method}, Path: {Path}, TraceId: {TraceId}",
                    context.Request.Method,
                    context.Request.Path,
                    context.TraceIdentifier);

                context.Abort();
                return;
            }
            catch (Microsoft.AspNetCore.Http.BadHttpRequestException ex)
            {
                if (context.RequestAborted.IsCancellationRequested)
                {
                    _logger.LogInformation(
                        "Incomplete HTTP request cancelled by client. Method: {Method}, Path: {Path}, TraceId: {TraceId}",
                        context.Request.Method,
                        context.Request.Path,
                        context.TraceIdentifier);

                    context.Abort();
                    return;
                }

                if (context.Response.HasStarted)
                {
                    throw;
                }

                _logger.LogWarning(
                    "Invalid HTTP request. Method: {Method}, Path: {Path}, StatusCode: {StatusCode}, TraceId: {TraceId}",
                    context.Request.Method,
                    context.Request.Path,
                    ex.StatusCode,
                    context.TraceIdentifier);

                var response = ResponseFactory.Failure<object>(
                    context,
                    "The HTTP request is invalid.",
                    ex.StatusCode,
                    "BAD_REQUEST");

                context.Response.Clear();
                context.Response.StatusCode = ex.StatusCode;
                context.Response.ContentType = "application/json";

                await context.Response.WriteAsJsonAsync(
                    response,
                    cancellationToken: context.RequestAborted);
            }
            catch (UnauthorizedAccessException ex)
            {
                await HandleExceptionAsync(
                    context,
                    ex,
                    HttpStatusCode.Unauthorized);
            }
            catch (AppException ex)
            {
                await HandleAppExceptionAsync(context, ex);
            }
            catch (KeyNotFoundException ex)
            {
                await HandleExceptionAsync(
                    context,
                    ex,
                    HttpStatusCode.NotFound);
            }
            catch (ArgumentException ex)
            {
                await HandleExceptionAsync(
                    context,
                    ex,
                    HttpStatusCode.BadRequest);
            }
            catch (Exception ex) when (context.Request.Path.StartsWithSegments("/api/puzzle") &&
                ex is RedisException or RedisTimeoutException)
            {
                _logger.LogWarning(ex, "Redis is unavailable for this puzzle request.");
                await HandleAppExceptionAsync(context, new AppException(503, "GAME_SESSION_UNAVAILABLE"));
            }
            catch (Exception ex)
            {
                await HandleExceptionAsync(
                    context,
                    ex,
                    HttpStatusCode.InternalServerError);
            }
        }

        // Yakalanan exception için standart API hata cevabı oluşturur.
        private async Task HandleExceptionAsync(
            HttpContext context,
            Exception exception,
            HttpStatusCode statusCode)
        {
            if (context.Response.HasStarted)
            {
                ExceptionDispatchInfo.Capture(exception).Throw();
                return;
            }

            _logger.LogError(
                exception,
                "Request failed. Method: {Method}, Path: {Path}, StatusCode: {StatusCode}",
                context.Request.Method,
                context.Request.Path,
                (int)statusCode);

            var message = statusCode switch
            {
                HttpStatusCode.Unauthorized => "Authentication is required or invalid.",
                HttpStatusCode.NotFound => "The requested resource was not found.",
                HttpStatusCode.BadRequest => "The request is invalid.",
                _ => "An unexpected error occurred."
            };

            var errorCode = statusCode switch
            {
                HttpStatusCode.BadRequest => "BAD_REQUEST",
                HttpStatusCode.Unauthorized => "UNAUTHORIZED",
                HttpStatusCode.NotFound => "RESOURCE_NOT_FOUND",
                HttpStatusCode.InternalServerError =>
                    "INTERNAL_SERVER_ERROR",
                _ => "UNKNOWN_ERROR"
            };

            var errors = (List<string>?)null;

            var response = ResponseFactory.Failure<object>(
                context,
                message,
                (int)statusCode,
                errorCode,
                errors);

            context.Response.Clear();
            context.Response.StatusCode = (int)statusCode;
            context.Response.ContentType = "application/json";

            await context.Response.WriteAsJsonAsync(response);
        }

        private async Task HandleAppExceptionAsync(
            HttpContext context,
            AppException exception)
        {
            if (context.Response.HasStarted)
            {
                ExceptionDispatchInfo.Capture(exception).Throw();
                return;
            }

            _logger.LogInformation(
                exception,
                "Request rejected. ErrorCode: {ErrorCode}, Method: {Method}, Path: {Path}, StatusCode: {StatusCode}, TraceId: {TraceId}",
                exception.ErrorCode,
                context.Request.Method,
                context.Request.Path,
                exception.StatusCode,
                context.TraceIdentifier);
            var response = ResponseFactory.Failure<object>(
                context,
                "The request could not be completed.",
                exception.StatusCode,
                exception.ErrorCode);
            context.Response.Clear();
            context.Response.StatusCode = exception.StatusCode;
            context.Response.ContentType = "application/json";
            await context.Response.WriteAsJsonAsync(response);
        }
    }
}
