namespace DailyChessPuzzleApi.Middlewares
{
    public class CorrelationIdMiddleware
    {
        private readonly RequestDelegate _next;

        private const string HeaderName = "X-Correlation-ID";
        private const int MaxCorrelationIdLength = 100;

        public CorrelationIdMiddleware(RequestDelegate next)
        {
            _next = next;
        }

        public async Task InvokeAsync(HttpContext context)
        {
            var correlationId =
                context.Request.Headers[HeaderName]
                    .FirstOrDefault();

            if (string.IsNullOrWhiteSpace(correlationId) ||
                correlationId.Length > MaxCorrelationIdLength ||
                correlationId.Any(c => !IsValidCharacter(c)))
            {
                correlationId = Guid.NewGuid().ToString();
            }

            // Make the correlation ID available to ResponseFactory.
            context.Response.Headers[HeaderName] = correlationId;

            // Restore the header if another middleware clears it.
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

        private static bool IsValidCharacter(char character)
        {
            return char.IsAsciiLetterOrDigit(character)
                || character is '-' or '_' or '.';
        }
    }
}