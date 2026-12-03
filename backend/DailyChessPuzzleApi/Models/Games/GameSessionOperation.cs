namespace DailyChessPuzzleApi.Models.Games;

public sealed class GameSessionOperation
{
    public Guid OperationId { get; init; }

    public GameSessionOperationType Type { get; init; }

    public string? Move { get; init; }

    public int? ExpectedMoveIndex { get; init; }
}