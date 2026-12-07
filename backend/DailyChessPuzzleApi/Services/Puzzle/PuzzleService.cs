using System.Collections.Immutable;
using System.Diagnostics;
using System.Globalization;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Models.Games;
using DailyChessPuzzleApi.Services.Games;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Options;
using Npgsql;

namespace DailyChessPuzzleApi.Services
{
    public partial class PuzzleService : IPuzzleService
    {
        private int BonusDurationSeconds => _scoringSettings.BonusTimeLimitSeconds;
        private const int BonusMinimumRating = 2500;
        private static readonly SemaphoreSlim DailyPuzzleLoadGate = new(1, 1);

        private readonly ApplicationDbContext _context;
        private readonly ILogger<PuzzleService> _logger;
        private readonly IDailyPuzzleService _dailyPuzzleService;
        private readonly LeaderboardOutboxSignal? _outboxSignal;
        private readonly ScoringSettings _scoringSettings;
        private readonly IScoringService _scoringService;
        private readonly IPuzzleCacheService? _puzzleCacheService;
        private readonly PuzzleMoveValidator _moveValidator;
        private readonly IMemoryCache _memoryCache;
        private readonly IGameSessionStore _sessions;
        public PuzzleService(
            ApplicationDbContext context,
            ILogger<PuzzleService> logger,
            IDailyPuzzleService dailyPuzzleService,
            IMemoryCache memoryCache,
            IGameSessionStore sessions,
            LeaderboardOutboxSignal? outboxSignal = null,
            IOptions<ScoringSettings>? scoringOptions = null,
            IScoringService? scoringService = null,
            IPuzzleCacheService? puzzleCacheService = null,
            PuzzleMoveValidator? moveValidator = null)
        {
            _context = context;
            _sessions = sessions;
            _puzzleCacheService = puzzleCacheService;
            _moveValidator = moveValidator ?? new PuzzleMoveValidator();
            _logger = logger;
            _dailyPuzzleService = dailyPuzzleService;
            _outboxSignal = outboxSignal;
            _scoringSettings = scoringOptions?.Value ?? new ScoringSettings();
            _scoringService = scoringService ?? new ScoringService(Options.Create(_scoringSettings));
            _memoryCache = memoryCache;
        }

    }
}
