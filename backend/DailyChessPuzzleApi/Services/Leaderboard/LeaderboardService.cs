using System.Globalization;
using System.Security.Cryptography;
using System.Text;

using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Settings;

using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services
{
    public partial class LeaderboardService : ILeaderboardService
    {
        private readonly ApplicationDbContext _context;
        private readonly ILeaderboardCacheService _cacheService;
        private readonly IPublicIdService _publicIdService;
        private readonly ILogger<LeaderboardService> _logger;
        private readonly LeaderboardSettings _settings;

        private const string CachePrefix =
            "DailyChessPuzzle_leaderboard:v3";

        private const int CachePageSize = 50;

        private static readonly TimeSpan CustomRangeCacheDuration =
            TimeSpan.FromMinutes(60);

        public LeaderboardService(
            ApplicationDbContext context,
            ILeaderboardCacheService cacheService,
            IPublicIdService publicIdService,
            ILogger<LeaderboardService> logger,
            IOptions<LeaderboardSettings> options)
        {
            _context = context;
            _cacheService = cacheService;
            _publicIdService = publicIdService;
            _logger = logger;
            _settings = options.Value;
        }

    }
}
