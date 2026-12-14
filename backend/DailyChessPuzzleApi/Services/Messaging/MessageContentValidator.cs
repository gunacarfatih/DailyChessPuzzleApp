using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Messaging;

public sealed class MessageContentValidator(
    IOptions<MessagingSettings> options)
{
    public string Validate(string? content)
    {
        if (string.IsNullOrWhiteSpace(content))
        {
            throw new AppException(
                400, "MESSAGE_CONTENT_REQUIRED");
        }

        var normalized = content.Trim();

        if (normalized.Length >
            options.Value.MaximumMessageLength)
        {
            throw new AppException(
                400, "MESSAGE_CONTENT_TOO_LONG");
        }

        foreach (var character in normalized)
        {
            if (char.IsControl(character) &&
                character != '\n' &&
                character != '\r' &&
                character != '\t')
            {
                throw new AppException(
                    400, "INVALID_MESSAGE_CONTENT");
            }
        }

        return normalized;
    }
}