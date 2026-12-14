using Microsoft.AspNetCore.Authentication.JwtBearer;

namespace DailyChessPuzzleApi.Extensions;

public static class BattleAuthenticationExtensions
{
    public static IServiceCollection AddBattleAuthentication(
        this IServiceCollection services)
    {
        services.PostConfigure<JwtBearerOptions>(
            JwtBearerDefaults.AuthenticationScheme,
            options =>
            {
                var previous =
                    options.Events.OnMessageReceived;

                options.Events.OnMessageReceived =
                    async context =>
                    {
                        await previous(context);

                        if (context.Result is not null ||
                            !string.IsNullOrEmpty(
                                context.Token))
                        {
                            return;
                        }

                        if (context.Request.Headers
                            .ContainsKey("Authorization"))
                        {
                            return;
                        }

                        if (!string.Equals(
                            context.Request.Path.Value,
                            "/hubs/battle",
                            StringComparison.Ordinal))
                        {
                            return;
                        }

                        var token = context.Request
                            .Query["access_token"];

                        if (token.Count == 1 &&
                            !string.IsNullOrWhiteSpace(
                                token[0]))
                        {
                            context.Token = token[0];
                        }
                    };
            });

        return services;
    }
}