using Microsoft.Extensions.Configuration.Json;

namespace DailyChessPuzzleApi.Extensions;

public static class ApplicationConfigurationExtensions
{
    public static WebApplicationBuilder AddApplicationConfiguration(
        this WebApplicationBuilder builder)
    {
        // Defaults remain below appsettings, environment
        // variables and command-line overrides.
        string[] defaultFiles =
        [
            "BattleSettings.json",
            "MessagingSettings.json",
            "SocialSettings.json",
            "PracticeSettings.json",
            "RushSettings.json"
        ];

        foreach (var file in defaultFiles)
        {
            builder.Configuration.Sources.Insert(
                0,
                new JsonConfigurationSource
                {
                    Path = file,
                    Optional = false,
                    ReloadOnChange = false,
                    FileProvider = builder.Environment.ContentRootFileProvider
                });
        }

        return builder;
    }
}
