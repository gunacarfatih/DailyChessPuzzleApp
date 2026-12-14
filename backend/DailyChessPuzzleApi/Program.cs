using DailyChessPuzzleApi.Extensions;

var builder = WebApplication.CreateBuilder(args);

// Rush defaults remain below appsettings,
// environment variables and command-line overrides.
var rushDefaults =
    new Microsoft.Extensions.Configuration.Json.JsonConfigurationSource
    {
        Path = "RushSettings.json",
        Optional = false,
        ReloadOnChange = false,
        FileProvider = builder.Environment.ContentRootFileProvider
    };

var practiceDefaults =
    new Microsoft.Extensions.Configuration.Json.JsonConfigurationSource
    {
        Path = "PracticeSettings.json",
        Optional = false,
        ReloadOnChange = false,
        FileProvider = builder.Environment.ContentRootFileProvider
    };

builder.Configuration.Sources.Insert(0, practiceDefaults);
builder.Configuration.Sources.Insert(0, rushDefaults);

// Loglama yapılandırması.
builder.AddApplicationLogging();

// Uygulama servisleri ve yapılandırmaları.
builder.Services
    .AddApplicationSettings(builder.Configuration)
    .AddApplicationAuthentication(builder.Configuration, out var jwtSettings)
    .AddApplicationRateLimiting()
    .AddApplicationAuthServices(builder.Configuration, jwtSettings)
    .AddApplicationCache(builder.Configuration, out var redisConnectionString)
    .AddApplicationGameSessions(builder.Configuration)
    .AddApplicationSignalR(redisConnectionString)
    .AddApplicationDatabase(builder.Configuration)
    .AddApplicationControllers()
    .AddApplicationHealthChecks()
    .AddApplicationValidation()
    .AddApplicationServices()
    .AddApplicationScoring(builder.Configuration)
    .AddApplicationBackgroundServices()
    .AddApplicationSwagger();

var app = builder.Build();

// Veritabanı migration işlemleri.
await app.ApplyDatabaseMigrationsAsync();

// HTTP istek işleme hattı.
app.UseApplicationMiddleware(builder.Configuration);

// API ve SignalR endpoint eşleştirmeleri.
app.MapApplicationEndpoints();

app.Run();

// HTTP integration testleri için giriş noktası.
public partial class Program
{
}
