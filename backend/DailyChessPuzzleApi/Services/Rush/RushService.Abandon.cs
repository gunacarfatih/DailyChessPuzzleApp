using DailyChessPuzzleApi.DTOs.Rush;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Rush;

namespace DailyChessPuzzleApi.Services.Rush;

public sealed partial class RushService
{
    public async Task<RushSessionResponse> AbandonAsync(
        Guid sessionId,
        int? userId,
        string? clientId,
        CancellationToken cancellationToken = default)
    {
        for (int attempt = 0; attempt < 8; attempt++)
        {
            cancellationToken.ThrowIfCancellationRequested();

            var session = await GetOwnedSessionAsync(
                sessionId,
                userId,
                clientId,
                cancellationToken);

            if (session.Status != RushSessionStatus.Active)
            {
                if (!session.IsFinalized)
                {
                    await finalizer.FinalizeAsync(
                        session, cancellationToken);
                }

                return await GetAsync(
                    sessionId,
                    userId,
                    clientId,
                    cancellationToken);
            }

            var now = DateTime.UtcNow;

            if (rules.HasExpired(session, now))
            {
                return await GetAsync(
                    sessionId,
                    userId,
                    clientId,
                    cancellationToken);
            }

            Complete(
                session,
                RushSessionStatus.Abandoned,
                now);

            var result = await store.TryUpdateAsync(
                session,
                session.Version);

            if (result.Result is
                RushUpdateResult.VersionConflict or
                RushUpdateResult.InvalidStatus or
                RushUpdateResult.TimeExpired)
            {
                continue;
            }

            if (result.Result == RushUpdateResult.NotFound)
            {
                throw new AppException(
                    404, "RUSH_SESSION_NOT_FOUND");
            }

            if (result.Result != RushUpdateResult.Success)
            {
                throw new AppException(
                    503, "RUSH_SESSION_UNAVAILABLE");
            }

            await finalizer.FinalizeAsync(
                session, cancellationToken);

            return await GetAsync(
                sessionId,
                userId,
                clientId,
                cancellationToken);
        }

        throw new AppException(
            409, "SESSION_VERSION_CONFLICT");
    }
}
