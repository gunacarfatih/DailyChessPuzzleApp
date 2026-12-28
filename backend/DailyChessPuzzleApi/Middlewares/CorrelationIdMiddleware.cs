namespace DailyChessPuzzleApi.Middlewares;

public class CorrelationIdMiddleware
{
    private readonly RequestDelegate _next;

    private const string HeaderName = "X-Correlation-ID";
    private const int MaxCorrelationIdLength = 100;

    private static readonly object CorrelationIdKey = new();

    public CorrelationIdMiddleware(RequestDelegate next)
    {
        _next = next;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        var values = context.Request.Headers[HeaderName];

        var correlationId = values.Count == 1
            ? values[0]
            : null;

        if (string.IsNullOrWhiteSpace(correlationId) ||
            correlationId.Length > MaxCorrelationIdLength ||
            correlationId.Any(c => !IsValidCharacter(c)))
        {
            correlationId = Guid.NewGuid().ToString();
        }

        context.Items[CorrelationIdKey] = correlationId;
        context.Response.Headers[HeaderName] = correlationId;

        context.Response.OnStarting(() =>
        {
            context.Response.Headers[HeaderName] = correlationId;

            return Task.CompletedTask;
        });

        using (Serilog.Context.LogContext.PushProperty(
            "CorrelationId",
            correlationId))
        {
            await _next(context);
        }
    }

    internal static string GetCorrelationId(HttpContext context)
    {
        if (context.Items.TryGetValue(
                CorrelationIdKey,
                out var value) &&
            value is string correlationId)
        {
            return correlationId;
        }

        return context.Response.Headers[HeaderName]
            .FirstOrDefault() ?? context.TraceIdentifier;
    }

    private static bool IsValidCharacter(char character)
    {
        return char.IsAsciiLetterOrDigit(character)
            || character is '-' or '_' or '.';
    }
}
