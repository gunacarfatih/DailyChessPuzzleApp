using Microsoft.AspNetCore.Http;

namespace DailyChessPuzzleApi.Services.Security;

public sealed class RefreshTokenCookieService
{
    public const string CookieName = "__Secure-checkrix-refresh";

    private const string CookiePath = "/api/auth/web";

    public void Write(
        HttpResponse response,
        string refreshToken,
        DateTimeOffset expiresAt)
    {
        var options = CreateOptions();
        options.Expires = expiresAt;

        response.Cookies.Append(
            CookieName,
            refreshToken,
            options);
    }

    public string? Read(HttpRequest request)
    {
        return request.Cookies.TryGetValue(
            CookieName,
            out var token)
            ? token
            : null;
    }

    public void Clear(HttpResponse response)
    {
        response.Cookies.Delete(
            CookieName,
            CreateOptions());
    }

    private static CookieOptions CreateOptions()
    {
        return new CookieOptions
        {
            HttpOnly = true,
            Secure = true,
            SameSite = SameSiteMode.Strict,
            Path = CookiePath,
            IsEssential = true
        };
    }
}
