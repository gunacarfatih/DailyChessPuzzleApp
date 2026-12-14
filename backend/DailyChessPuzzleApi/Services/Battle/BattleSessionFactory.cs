using DailyChessPuzzleApi.Models.Battle;
using DailyChessPuzzleApi.Settings;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Battle;

public sealed class BattleSessionFactory(
    IOptions<BattleSettings> options,
    BattlePuzzleSequenceService sequence)
{
    public async Task<BattleSession?> CreateAsync(
        int firstUserId,
        int firstRating,
        int secondUserId,
        int secondRating,
        int durationSeconds,
        BattleMatchType type,
        Guid? invitationId = null,
        Guid? rematchOfId = null,
        CancellationToken cancellationToken = default)
    {
        if (firstUserId <= 0 ||
            secondUserId <= 0 ||
            firstUserId == secondUserId ||
            firstRating < 0 ||
            secondRating < 0 ||
            !Enum.IsDefined(type) ||
            !options.Value.AllowedDurationSeconds
                .Contains(durationSeconds))
        {
            throw new ArgumentException(
                "Invalid Battle participants or settings.");
        }

        var now = DateTime.UtcNow;

        var session = new BattleSession
        {
            Id = Guid.NewGuid(),
            Type = type,
            Status = BattleMatchStatus.Waiting,
            DurationSeconds = durationSeconds,

            RatingDay =
                type == BattleMatchType.RankedFriendly
                    ? DateOnly.FromDateTime(now)
                    : null,
            CreatedAtUtc = now,
            InvitationId = invitationId,
            RematchOfId = rematchOfId,

            PlayerA = new BattlePlayerState
            {
                UserId = firstUserId,
                RatingAtStart = firstRating
            },

            PlayerB = new BattlePlayerState
            {
                UserId = secondUserId,
                RatingAtStart = secondRating
            }
        };

        var available = await sequence.EnsurePuzzleAsync(
            session,
            session.PlayerA,
            DateOnly.FromDateTime(now),
            cancellationToken);

        return available ? session : null;
    }
}