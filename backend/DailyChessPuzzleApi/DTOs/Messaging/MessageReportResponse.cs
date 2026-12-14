using DailyChessPuzzleApi.Models.Messaging;

namespace DailyChessPuzzleApi.DTOs.Messaging;

public sealed record MessageReportResponse(
    Guid ReportId,
    MessageReportStatus Status,
    DateTime CreatedAtUtc);