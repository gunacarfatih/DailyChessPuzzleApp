namespace DailyChessPuzzleApi.Services.Rush;

public sealed class RushLeaderboardOutboxSignal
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
