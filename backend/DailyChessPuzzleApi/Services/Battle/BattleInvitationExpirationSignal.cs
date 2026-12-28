namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleInvitationExpirationSignal
{
    private readonly SemaphoreSlim _signal = new(0, 1);

    public void Notify()
    {
        try
        {
            _signal.Release();
        }
        catch (SemaphoreFullException)
        {
            // A notification is already waiting.
        }
    }

    public Task<bool> WaitAsync(
        TimeSpan timeout,
        CancellationToken cancellationToken)
    {
        return _signal.WaitAsync(
            timeout,
            cancellationToken);
    }
}
