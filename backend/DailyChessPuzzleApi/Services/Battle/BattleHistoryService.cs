using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Battle;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Services.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleHistoryService(
    ApplicationDbContext context,
    IPublicIdService publicIds)
{
    public async Task<IReadOnlyList<BattleHistoryItemDto>>
        GetAsync(
            int userId,
            int page = 1,
            int pageSize = 20,
            BattleMatchType? type = null,
            CancellationToken cancellationToken = default)
    {
        if (page < 1 ||
            page > 10000 ||
            pageSize < 1 ||
            pageSize > 50 ||
            (type.HasValue &&
             !Enum.IsDefined(type.Value)))
        {
            throw new AppException(
                400, "BATTLE_INVALID_HISTORY_FILTER");
        }

        var query =
            from result in context.BattlePlayerResults
                .AsNoTracking()

            join match in context.BattleMatches
                .AsNoTracking()
                on result.MatchId equals match.Id

            join opponent in context.BattlePlayerResults
                .AsNoTracking()
                on result.MatchId equals opponent.MatchId

            join user in context.Users.AsNoTracking()
                on opponent.UserId equals (int?)user.Id
                into opponentUsers

            from opponentUser in
                opponentUsers.DefaultIfEmpty()

            where result.UserId == userId &&
                result.PlayerSlot != opponent.PlayerSlot &&
                match.CompletedAtUtc != null &&
                (!type.HasValue || match.Type == type.Value)

            orderby match.CompletedAtUtc descending,
                match.Id descending

            select new
            {
                Match = match,
                Result = result,
                OpponentScore = opponent.Score,
                OpponentId = opponent.UserId,
                OpponentUsername = opponentUser == null
                    ? null
                    : opponentUser.Username
            };

        var rows = await query
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync(cancellationToken);

        return rows.Select(x =>
            new BattleHistoryItemDto(
                x.Match.Id,
                x.Match.Type,
                x.Result.Outcome,
                x.Match.CompletionReason!.Value,
                x.Match.DurationSeconds,
                x.OpponentId.HasValue
                    ? publicIds.Generate(
                        x.OpponentId.Value)
                    : null,
                x.OpponentUsername,
                x.Result.Score,
                x.OpponentScore,
                x.Result.SolvedCount,
                x.Result.SkippedCount,
                x.Result.WrongMoves,
                x.Result.RatingBefore,
                x.Result.RatingAfter,
                x.Result.RatingChange,
                x.Result.IsForfeit,
                x.Match.CompletedAtUtc!.Value))
            .ToArray();
    }
}