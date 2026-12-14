using DailyChessPuzzleApi.Hubs;

namespace DailyChessPuzzleApi.Extensions;

public static class BattleEndpointExtensions
{
    public static WebApplication MapBattleEndpoints(
        this WebApplication app)
    {
        app.MapHub<BattleHub>(
            "/hubs/battle",
            options =>
            {
                options.CloseOnAuthenticationExpiration =
                    true;

                options.ApplicationMaxBufferSize =
                    32768;

                options.TransportMaxBufferSize =
                    32768;
            })
            .RequireAuthorization()
            .RequireRateLimiting("battle-connect");

        return app;
    }
}