using System.Diagnostics;
using System.Text.Json;
using DailyChessPuzzleApi.DTOs;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Services.Games;
using Microsoft.EntityFrameworkCore;
using StackExchange.Redis;

namespace DailyChessPuzzleApi.Services;

public partial class PuzzleService
{
    internal async Task RecoverGameAsync(
        GameSession game,
        CancellationToken cancellationToken)
    {
        try
        {
            if (game.Status == GameSessionStatus.Active)
            {
                var now = DateTime.UtcNow;

                var puzzle = await GetCachedPuzzleAsync(
                    game.PuzzleId, cancellationToken);

                if (ApplyScoreDepletion(
                    game, puzzle,
                    GetScoreEvaluationTime(game, now)))
                {
                    var update = await _sessions.TryUpdateAsync(
                        game, game.Version);

                    if (update != GameSessionUpdateResult.Success)
                        return;
                }
                else if (game.Type == GameSessionType.Bonus &&
                         now >= game.DeadlineUtc)
                {
                    if (!await ExpireBonusAsync(game))
                        return;
                }
                else
                {
                    return;
                }
            }

            if (game.Type == GameSessionType.Daily)
            {
                await PersistDailyGameAsync(
                    game, cancellationToken);
            }
            else if (game.IsScoreDepleted ||
                     !game.IsSolved ||
                     game.Status == GameSessionStatus.PendingFinalization ||
                     DateTime.UtcNow >= game.DeadlineUtc)
            {
                await PersistBonusGameAsync(
                    game, cancellationToken);
            }
        }
        catch (AppException exception)
            when (exception.ErrorCode == "INVALID_ACCESS_TOKEN")
        {
            var current = await _sessions.GetAsync(
                game.Type, game.Id);

            if (current != null)
                await MarkFinalizedAsync(
                    await BeginFinalizationAsync(current));
        }
    }

    private async Task<GameSession> BeginFinalizationAsync(GameSession game)
    {
        while (game.Status is GameSessionStatus.Solved or GameSessionStatus.Expired)
        {
            game.Status = GameSessionStatus.PendingFinalization;
            var result = await _sessions.TryUpdateAsync(game, game.Version);
            if (result == GameSessionUpdateResult.Success)
                return game;
            if (result != GameSessionUpdateResult.VersionConflict && result != GameSessionUpdateResult.InvalidStatus)
                throw new AppException(503, "GAME_SESSION_UNAVAILABLE");

            game = await _sessions.GetAsync(game.Type, game.Id)
                ?? throw new AppException(503, "GAME_SESSION_UNAVAILABLE");
        }

        if (game.Status is not (GameSessionStatus.PendingFinalization or GameSessionStatus.Finalized))
            throw new AppException(409, "SESSION_NOT_COMPLETED");
        return game;
    }

    private async Task MarkFinalizedAsync(GameSession game)
    {
        if (game.IsFinalized)
            return;

        game.Status = GameSessionStatus.Finalized;
        var result = await _sessions.TryUpdateAsync(game, game.Version);
        if (result == GameSessionUpdateResult.Success)
            return;

        var latest = await _sessions.GetAsync(game.Type, game.Id);
        if (latest?.IsFinalized != true)
            throw new AppException(503, "GAME_SESSION_UNAVAILABLE");
    }

    private async Task PersistDailyGameAsync(GameSession game, CancellationToken cancellationToken)
    {
        game = await BeginFinalizationAsync(game);
        if (game.IsFinalized)
            return;

        await using (var transaction = await _context.Database.BeginTransactionAsync(cancellationToken))
        {
            var session = await GetLockedDailySessionAsync(game.Id, game.UserId, game.ClientId, cancellationToken);
            var outboxCreated = false;
            if (session != null && !session.IsCompleted)
            {
                if (session.PuzzleId != game.PuzzleId || session.PuzzleDate != game.PuzzleDate)
                    throw new AppException(409, "SESSION_CONFLICT");

                ApplyDailyProgress(session, game);
                if (game.IsSolved || game.IsScoreDepleted)
                {
                    var puzzle = await GetCachedPuzzleAsync(session.PuzzleId, cancellationToken);
                    (_, outboxCreated) = await FinalizeDailySessionAsync(session, puzzle, session.PuzzleDate, cancellationToken);
                    if (outboxCreated && !session.IsScoreDepleted && session.CompletedScore > 0m && session.UserId.HasValue && session.WrongMoves == 0 && !session.UsedHint)
                        await TryCreateBonusAssignmentAsync(session.UserId.Value, session.PuzzleId, session.PuzzleDate, cancellationToken);
                }
                else
                {
                    session.IsCompleted = true;
                    await _context.SaveChangesAsync(cancellationToken);
                }
            }

            await transaction.CommitAsync(cancellationToken);
            if (outboxCreated)
                _outboxSignal?.Notify();
        }

        await MarkFinalizedAsync(game);
    }

    private async Task<BonusPuzzleSubmitResponse> PersistBonusGameAsync(GameSession game, CancellationToken cancellationToken)
    {
        game = await BeginFinalizationAsync(game);
        var response = await PersistBonusAsync(game.UserId!.Value, game.PuzzleDate, game, cancellationToken);
        await MarkFinalizedAsync(game);
        return response;
    }

    private static void ApplyDailyProgress(PuzzleGameSession session, GameSession game)
    {
        session.CurrentMoveIndex = game.CurrentMoveIndex;
        session.WrongMoves = game.WrongMoves;
        session.UsedHint = game.UsedHint;
        session.HintCount = game.HintCount;
        session.IsScoreDepleted = game.IsScoreDepleted;
        session.LastHintMoveIndex = game.LastHintMoveIndex;
        session.CompletedAtUtc = game.CompletedAtUtc;
        session.IsCompleted = game.IsSolved || game.IsScoreDepleted;
        session.CompensatedOpponentMoves = game.CompensatedOpponentMoves;
        session.ServerCompensationMilliseconds = game.ServerCompensationMilliseconds;
        session.NextMoveAllowedAtUtc = game.NextMoveAllowedAtUtc;
        session.TotalElapsedMilliseconds = game.TotalElapsedMilliseconds;
        session.AnimationCompensationMilliseconds = game.AnimationCompensationMilliseconds;
        session.AdjustedElapsedMilliseconds = game.AdjustedElapsedMilliseconds;
        session.CompletedScore = game.CompletedScore;
    }

    private static void ApplyBonusProgress(BonusPuzzleAssignment assignment, GameSession game)
    {
        assignment.CountryCode = game.CountryCode;
        assignment.StartedAtUtc = game.StartedAtUtc;
        assignment.CurrentMoveIndex = game.CurrentMoveIndex;
        assignment.WrongMoves = game.WrongMoves;
        assignment.UsedHint = game.UsedHint;
        assignment.HintCount = game.HintCount;
        assignment.IsScoreDepleted = game.IsScoreDepleted;
        assignment.LastHintMoveIndex = game.LastHintMoveIndex;
        assignment.CompletedAtUtc = game.CompletedAtUtc;
        assignment.CompensatedOpponentMoves = game.CompensatedOpponentMoves;
        assignment.ServerCompensationMilliseconds = game.ServerCompensationMilliseconds;
        assignment.NextMoveAllowedAtUtc = game.NextMoveAllowedAtUtc;
        assignment.TotalElapsedMilliseconds = game.TotalElapsedMilliseconds;
        assignment.AnimationCompensationMilliseconds = game.AnimationCompensationMilliseconds;
        assignment.AdjustedElapsedMilliseconds = game.AdjustedElapsedMilliseconds;
    }
}
