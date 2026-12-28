namespace DailyChessPuzzleApi.Helpers;

internal static class ClientIdHelper
{
    internal const int MaximumLength = 100;

    internal static string? Normalize(string? clientId)
    {
        return string.IsNullOrWhiteSpace(clientId)
            ? null
            : clientId.Trim();
    }

    internal static bool IsTooLong(string? clientId)
    {
        return clientId?.Length > MaximumLength;
    }
}
