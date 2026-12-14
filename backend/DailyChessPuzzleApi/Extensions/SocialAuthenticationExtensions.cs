using Microsoft.AspNetCore.Authentication.JwtBearer;

namespace DailyChessPuzzleApi.Extensions;

public static class SocialAuthenticationExtensions
{
    public static IServiceCollection AddSocialAuthentication(
        this IServiceCollection services)
    {
        services.PostConfigure<JwtBearerOptions>(
            JwtBearerDefaults.AuthenticationScheme,
            options =>
            {
                options.Events ??= new JwtBearerEvents();

                var previousHandler =
                    options.Events.OnMessageReceived;

                options.Events.OnMessageReceived =
                    async context =>
                    {
                        if (previousHandler != null)
                            await previousHandler(context);

                        if (context.Result != null ||
                            !string.IsNullOrWhiteSpace(context.Token))
                        {
                            return;
                        }

                        if (!context.Request.Path
                            .StartsWithSegments("/hubs/social"))
                        {
                            return;
                        }

                        if (context.Request.Headers
                            .ContainsKey("Authorization"))
                        {
                            return;
                        }

                        var token =
                            context.Request.Query["access_token"];

                        if (token.Count == 1 &&
                            !string.IsNullOrWhiteSpace(token[0]))
                        {
                            context.Token = token[0];
                        }
                    };
            });

        return services;
    }
}