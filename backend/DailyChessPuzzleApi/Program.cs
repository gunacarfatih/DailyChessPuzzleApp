using DailyChessPuzzleApi.Extensions;

var builder = WebApplication.CreateBuilder(args);

builder.AddApplicationConfiguration();
builder.AddApplicationLogging();
builder.AddApplicationDependencies();

var app = builder.Build();

await app.ApplyDatabaseMigrationsAsync();

app.UseApplicationMiddleware(builder.Configuration);
app.MapAllApplicationEndpoints();

app.Run();

// Entry point for HTTP integration tests.
public partial class Program
{
}
