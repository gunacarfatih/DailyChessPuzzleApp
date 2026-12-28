using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Services.Interfaces;
using Microsoft.EntityFrameworkCore;
using Npgsql;

namespace DailyChessPuzzleApi.Services
{
    public class DailyPuzzleService : IDailyPuzzleService
    {
        private const int MaxAssignmentAttempts = 8;

        private const string DateAudienceIndex =
            "IX_DailyPuzzles_PuzzleDate_Audience";

        private const string PuzzleIdIndex =
            "IX_DailyPuzzles_PuzzleId";

        private readonly ApplicationDbContext _context;
        private readonly ILogger<DailyPuzzleService> _logger;

        public DailyPuzzleService(
            ApplicationDbContext context,
            ILogger<DailyPuzzleService> logger)
        {
            _context = context;
            _logger = logger;
        }

        public async Task AssignDailyPuzzleAsync(
            DateOnly puzzleDate,
            CancellationToken cancellationToken = default)
        {
            await AssignPuzzleForAudienceAsync(
                puzzleDate,
                PuzzleAudience.Guest,
                cancellationToken);

            await AssignPuzzleForAudienceAsync(
                puzzleDate,
                PuzzleAudience.Registered,
                cancellationToken);
        }

        private async Task AssignPuzzleForAudienceAsync(
            DateOnly puzzleDate,
            PuzzleAudience audience,
            CancellationToken cancellationToken)
        {
            DbUpdateException? lastConflict = null;

            for (var attempt = 1;
                 attempt <= MaxAssignmentAttempts;
                 attempt++)
            {
                cancellationToken.ThrowIfCancellationRequested();

                if (await AssignmentExistsAsync(
                    puzzleDate,
                    audience,
                    cancellationToken))
                {
                    _logger.LogInformation(
                        "Daily puzzle already assigned. Date: {PuzzleDate}, Audience: {Audience}",
                        puzzleDate,
                        audience);

                    return;
                }

                // Daha önce günlük bulmaca olarak kullanılmamış
                // aktif bulmacaları seç.
                var candidates = _context.Puzzles
                    .Where(p =>
                        p.IsActive &&
                        !_context.DailyPuzzles.Any(
                            dp => dp.PuzzleId == p.Id));

                var candidate = await PuzzleSelectionService.SelectAsync(
                    _context,
                    candidates,
                    cancellationToken);

                if (candidate is null)
                {
                    // Seçim sırasında başka bir işlem atamayı
                    // tamamlamış olabilir.
                    if (await AssignmentExistsAsync(
                        puzzleDate,
                        audience,
                        cancellationToken))
                    {
                        return;
                    }

                    _logger.LogWarning(
                        "No available active puzzle found. Date: {PuzzleDate}, Audience: {Audience}",
                        puzzleDate,
                        audience);

                    throw new InvalidOperationException(
                        "No available puzzles found.");
                }

                var assignment = new DailyPuzzle
                {
                    PuzzleId = candidate.Id,
                    PuzzleDate = puzzleDate,
                    Audience = audience
                };

                await _context.DailyPuzzles.AddAsync(
                    assignment,
                    cancellationToken);

                try
                {
                    await _context.SaveChangesAsync(
                        cancellationToken);

                    _logger.LogInformation(
                        "Daily puzzle assigned successfully. PuzzleId: {PuzzleId}, Date: {PuzzleDate}, Audience: {Audience}",
                        candidate.Id,
                        puzzleDate,
                        audience);

                    return;
                }
                catch (DbUpdateException ex)
                    when (IsAssignmentConflict(ex))
                {
                    // Başarısız kayıt sonraki SaveChanges
                    // işlemlerinde tekrar gönderilmemeli.
                    _context.Entry(assignment).State =
                        EntityState.Detached;

                    lastConflict = ex;

                    // Aynı gün ve kullanıcı grubu başka bir işlem
                    // tarafından tamamlandıysa yeniden atama yapma.
                    if (await AssignmentExistsAsync(
                        puzzleDate,
                        audience,
                        cancellationToken))
                    {
                        _logger.LogInformation(
                            "Daily puzzle was assigned by another request. Date: {PuzzleDate}, Audience: {Audience}",
                            puzzleDate,
                            audience);

                        return;
                    }

                    _logger.LogWarning(
                        "Daily puzzle assignment conflict. PuzzleId: {PuzzleId}, Date: {PuzzleDate}, Audience: {Audience}, Attempt: {Attempt}, MaxAttempts: {MaxAttempts}",
                        candidate.Id,
                        puzzleDate,
                        audience,
                        attempt,
                        MaxAssignmentAttempts);

                    // Bir sonraki denemede aday sorgusu yeniden
                    // çalışır ve kullanılmış bulmaca elenir.
                }
            }

            if (await AssignmentExistsAsync(
                puzzleDate,
                audience,
                cancellationToken))
            {
                return;
            }

            _logger.LogError(
                "Daily puzzle assignment retry limit reached. Date: {PuzzleDate}, Audience: {Audience}, MaxAttempts: {MaxAttempts}",
                puzzleDate,
                audience,
                MaxAssignmentAttempts);

            throw new InvalidOperationException(
                "Daily puzzle assignment retry limit reached.",
                lastConflict);
        }

        private Task<bool> AssignmentExistsAsync(
            DateOnly puzzleDate,
            PuzzleAudience audience,
            CancellationToken cancellationToken)
        {
            return _context.DailyPuzzles
                .AnyAsync(
                    dp =>
                        dp.PuzzleDate == puzzleDate &&
                        dp.Audience == audience,
                    cancellationToken);
        }

        private static bool IsAssignmentConflict(
            DbUpdateException exception)
        {
            return exception.InnerException is PostgresException postgres &&
                   postgres.SqlState == PostgresErrorCodes.UniqueViolation &&
                   (postgres.ConstraintName == DateAudienceIndex ||
                    postgres.ConstraintName == PuzzleIdIndex);
        }
    }
}
