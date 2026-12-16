using DailyChessPuzzleApi.DTOs.Rush;

namespace DailyChessPuzzleApi.Services.Rush;

public interface IRushService
{
    Task<RushSessionResponse> StartAsync(
        int durationSeconds,
        int? userId,
        string? clientId,
        CancellationToken cancellationToken = default);

    Task<RushSessionResponse> GetAsync(
        Guid sessionId,
        int? userId,
        string? clientId,
        CancellationToken cancellationToken = default);

    Task<RushSessionResponse> SubmitMoveAsync(
        Guid sessionId,
        int? userId,
        string? clientId,
        RushMoveRequest request,
        CancellationToken cancellationToken = default);

    Task<RushSessionResponse> AbandonAsync(
        Guid sessionId,
        int? userId,
        string? clientId,
        CancellationToken cancellationToken = default);

    Task RecoverAsync(
        Guid sessionId,
        CancellationToken cancellationToken = default);
}
