using DailyChessPuzzleApi.Hubs;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Extensions;

public static class SocialEndpointExtensions
{
    public static WebApplication MapSocialEndpoints(
        this WebApplication app)
    {
        app.MapHub<SocialHub>(
                "/hubs/social",
                options =>
                {
                    options.CloseOnAuthenticationExpiration = true;
                    options.ApplicationMaxBufferSize = 32768;
                    options.TransportMaxBufferSize = 32768;
                })
            .RequireAuthorization()
            .RequireRateLimiting("social-connect");

        return app;
    }
}