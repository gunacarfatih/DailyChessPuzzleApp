using DailyChessPuzzleApi.DTOs.Practice;

namespace DailyChessPuzzleApi.Services.Practice;

public interface IPracticeService
{
    Task<PracticeSessionResponse> StartAsync(
        PracticeStartRequest request,
        int? userId,
        string? clientId,
        CancellationToken cancellationToken = default);

    Task<PracticeSessionResponse> GetAsync(
        Guid sessionId,
        int? userId,
        string? clientId,
        CancellationToken cancellationToken = default);

    Task<PracticeSessionResponse> ApplyAsync(
        Guid sessionId,
        int? userId,
        string? clientId,
        PracticeActionRequest request,
        CancellationToken cancellationToken = default);
}