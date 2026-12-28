using DailyChessPuzzleApi.Services.Security;
using DailyChessPuzzleApi.Services.Rush;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Logging;
using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Settings;
using DailyChessPuzzleApi.Exceptions;
using Google.Apis.Auth;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using Npgsql;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;

namespace DailyChessPuzzleApi.Services
{
    public partial class AuthService : IAuthService
    {
        private readonly ApplicationDbContext _context;
        private readonly IPasswordHasher<User> _passwordHasher;
        private readonly JwtSettings _jwtSettings;
        private readonly IConfiguration _configuration;
        private readonly IEmailSender _emailSender;
        private readonly IGoogleTokenValidator _googleTokenValidator;
        private readonly ILogger<AuthService> _logger;
        private readonly OtpHashService _otpHashService;
        private readonly RushLeaderboardOutboxSignal? _rushOutboxSignal;
        private readonly LeaderboardOutboxSignal? _leaderboardOutboxSignal;

        public AuthService(
            ApplicationDbContext context,
            IPasswordHasher<User> passwordHasher,
            IOptions<JwtSettings> jwtOptions,
            IConfiguration configuration,
            IEmailSender emailSender,
            OtpHashService otpHashService,
            IGoogleTokenValidator? googleTokenValidator = null,
            ILogger<AuthService>? logger = null,
            RushLeaderboardOutboxSignal? rushOutboxSignal = null,
            LeaderboardOutboxSignal? leaderboardOutboxSignal = null)
        {
            _context = context;
            _passwordHasher = passwordHasher;
            _jwtSettings = jwtOptions.Value;
            _configuration = configuration;
            _emailSender = emailSender;
            _otpHashService = otpHashService;
            _rushOutboxSignal = rushOutboxSignal;
            _leaderboardOutboxSignal = leaderboardOutboxSignal;
            _logger = logger ?? NullLogger<AuthService>.Instance;

            _googleTokenValidator = googleTokenValidator
                ?? new GoogleTokenValidator(configuration);
        }

    }
}
