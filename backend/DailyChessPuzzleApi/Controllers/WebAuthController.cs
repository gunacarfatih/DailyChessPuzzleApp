using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Responses;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Services.Security;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[AllowAnonymous]
[Route("api/auth/web")]
[ResponseCache(
    NoStore = true,
    Location = ResponseCacheLocation.None)]
public sealed class WebAuthController : ControllerBase
{
    private readonly IAuthService _authService;
    private readonly RefreshTokenCookieService _cookies;

    public WebAuthController(
        IAuthService authService,
        RefreshTokenCookieService cookies)
    {
        _authService = authService;
        _cookies = cookies;
    }

    private bool IsTrustedRequest()
    {
        return Request.Headers.TryGetValue(
                   "X-Checkrix-CSRF", out var value)
               && value.Count == 1
               && value[0] == "1";
    }

    [HttpPost("login")]
    [EnableRateLimiting("auth-login")]
    public async Task<IActionResult> Login(
        [FromBody] LoginRequest request,
        CancellationToken cancellationToken)
    {
        if (!IsTrustedRequest())
            return StatusCode(403);

        var result = await _authService.LoginAsync(
            request,
            cancellationToken);

        return CreateWebResponse(result);
    }

    [HttpPost("google")]
    [EnableRateLimiting("auth-google")]
    public async Task<IActionResult> GoogleLogin(
        [FromBody] GoogleLoginRequest request,
        CancellationToken cancellationToken)
    {
        if (!IsTrustedRequest())
            return StatusCode(403);

        var result = await _authService.GoogleLoginAsync(
            request,
            cancellationToken);

        return CreateWebResponse(result);
    }

    [HttpPost("refresh")]
    [EnableRateLimiting("auth-refresh")]
    public async Task<IActionResult> Refresh(
        CancellationToken cancellationToken)
    {
        if (!IsTrustedRequest())
            return StatusCode(403);

        var token = _cookies.Read(Request);

        if (string.IsNullOrWhiteSpace(token))
            return Unauthorized();

        try
        {
            var result = await _authService.RefreshAsync(
                new RefreshTokenRequest
                {
                    RefreshToken = token
                },
                cancellationToken);

            return CreateWebResponse(result);
        }
        catch (AppException ex) when (
            (ex.StatusCode == 401 &&
                ex.ErrorCode is "INVALID_REFRESH_TOKEN"
                    or "REFRESH_TOKEN_REUSE_DETECTED") ||
            (ex.StatusCode == 403 &&
                ex.ErrorCode == "EMAIL_VERIFICATION_REQUIRED"))
        {
            Response.OnStarting(() =>
            {
                _cookies.Clear(Response);
                return Task.CompletedTask;
            });

            throw;
        }
    }

    [HttpPost("logout")]
    [EnableRateLimiting("auth-sensitive")]
    public async Task<IActionResult> Logout(
        CancellationToken cancellationToken)
    {
        if (!IsTrustedRequest())
            return StatusCode(403);

        var token = _cookies.Read(Request);

        if (!string.IsNullOrWhiteSpace(token))
        {
            await _authService.LogoutAsync(
                new RefreshTokenRequest
                {
                    RefreshToken = token
                },
                cancellationToken);
        }

        _cookies.Clear(Response);

        return Ok(ResponseFactory.Success(
            HttpContext,
            "Session logged out successfully.",
            new { LoggedOut = true }));
    }

    private IActionResult CreateWebResponse(
        AuthResponse result)
    {
        _cookies.Write(
            Response,
            result.RefreshToken,
            result.RefreshTokenExpiresAtUtc);

        return Ok(ResponseFactory.Success(
            HttpContext,
            "Authentication completed successfully.",
            new
            {
                result.UserId,
                result.Username,
                result.FirstName,
                result.LastName,
                result.Email,
                result.CountryCode,
                result.EmailVerified,
                result.HasPassword,
                result.HasGoogleAccount,
                result.AccessToken,
                result.ExpiresAtUtc,
                result.RefreshTokenExpiresAtUtc
            }));
    }
}
