using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Services.Interfaces;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleResponseFactory(
    BattleGameEngine engine,
    BattleScoringService scoring,
    IPuzzleCacheService puzzleCache,
    IPublicIdService publicIds)
{
    public async Task<BattleSessionResponse> CreateAsync(
        BattleSession session,
        int userId,
        bool? isCorrect = null,
        bool puzzleSolved = false,
        string? opponentMove = null,
        decimal scoreChange = 0m,
        CancellationToken cancellationToken = default)
    {
        var player = engine.GetPlayer(session, userId);
        var opponent = engine.GetOpponent(session, userId);

        BattlePuzzleDto? puzzleDto = null;

        if (session.Status == BattleMatchStatus.Active &&
            !player.IsPuzzleSequenceExhausted &&
            player.PuzzlePosition < session.Puzzles.Count)
        {
            var entry = engine.GetCurrentPuzzle(
                session, player);

            var puzzle = await puzzleCache.GetAsync(
                entry.PuzzleId,
                cancellationToken);

            if (puzzle is null)
            {
                throw new InvalidOperationException(
                    "Battle puzzle is unavailable.");
            }

            puzzleDto = new BattlePuzzleDto(
                entry.PuzzleId,
                entry.Position,
                puzzle.Fen,
                entry.Rating,
                puzzle.Moves
                    .Take(player.CurrentMoveIndex)
                    .ToArray(),
                player.CurrentMoveIndex,
                player.CurrentPuzzleWrongMoves,
                scoring.GetSolvedPuzzleScore(
                    entry.Rating,
                    player.CurrentPuzzleWrongMoves));
        }

        BattleOutcome? outcome = session.Status switch
        {
            BattleMatchStatus.Cancelled =>
                BattleOutcome.Cancelled,

            BattleMatchStatus.Completed
                when session.WinnerUserId is null =>
                BattleOutcome.Draw,

            BattleMatchStatus.Completed
                when session.WinnerUserId == userId =>
                BattleOutcome.Win,

            BattleMatchStatus.Completed =>
                BattleOutcome.Loss,

            _ => null
        };

        return new BattleSessionResponse(
            session.Id,
            session.Type,
            session.Status,
            session.DurationSeconds,
            session.Version,
            DateTime.UtcNow,
            session.CreatedAtUtc,
            session.StartedAtUtc,
            session.DeadlineUtc,
            session.CompletedAtUtc,
            player.ReconnectDeadlineUtc,
            MapPlayer(player),
            MapPlayer(opponent),
            puzzleDto,
            outcome,
            session.CompletionReason,
            isCorrect,
            puzzleSolved,
            opponentMove,
            scoreChange);
    }

    private BattlePlayerDto MapPlayer(
        BattlePlayerState player)
    {
        return new BattlePlayerDto(
            publicIds.Generate(player.UserId),
            player.RatingAtStart,
            player.Score,
            player.SolvedCount,
            player.SkippedCount,
            player.WrongMoves,
            player.PuzzlePosition,
            player.IsConnected,
            player.IsForfeited,
            player.IsPuzzleSequenceExhausted, player.ActionVersion);
    }
}