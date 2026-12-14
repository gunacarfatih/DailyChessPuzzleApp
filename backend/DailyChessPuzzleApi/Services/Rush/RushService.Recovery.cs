using DailyChessPuzzleApi.Models.Rush;

namespace DailyChessPuzzleApi.Services.Rush;

public sealed partial class RushService
{
    public async Task RecoverAsync(
        Guid sessionId,
        CancellationToken cancellationToken = default)
    {
        for (int attempt = 0; attempt < 8; attempt++)
        {
            cancellationToken.ThrowIfCancellationRequested();

            var session = await store.GetAsync(sessionId);

            if (session == null || session.IsFinalized)
                return;

            if (session.Status == RushSessionStatus.Active)
            {
                if (!rules.HasExpired(session, DateTime.UtcNow))
                    return;

                Complete(
                    session,
                    RushSessionStatus.TimeExpired,
                    session.DeadlineUtc);

                var result = await store.TryUpdateAsync(
                    session, session.Version);

                if (result.Result is
                    RushUpdateResult.VersionConflict or
                    RushUpdateResult.InvalidStatus)
                    continue;

                if (result.Result != RushUpdateResult.Success)
                    throw new InvalidOperationException(
                        "Rush expiration failed.");
            }

            await finalizer.FinalizeAsync(
                session, cancellationToken);

            return;
        }

        throw new InvalidOperationException(
            "Rush recovery version conflict.");
    }
}