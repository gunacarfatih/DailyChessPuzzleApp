using System;
using System.IO;
using System.Text.RegularExpressions;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace DailyChessPuzzleApi.Controllers;

[ApiController]
[AllowAnonymous]
[Route("api/offline-practice")]
[EnableRateLimiting("puzzle-read")]
public sealed class OfflinePracticePacksController(IWebHostEnvironment environment) : ControllerBase
{
    private string PackRoot => Path.Combine(environment.ContentRootPath, "OfflinePracticePacks");

    [HttpGet("catalog")]
    [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
    public IActionResult Catalog()
    {
        var path = Path.Combine(PackRoot, "catalog.json");
        return System.IO.File.Exists(path)
            ? PhysicalFile(path, "application/json; charset=utf-8")
            : NotFound();
    }

    [HttpGet("packs/{id}/{version:int}")]
    [ResponseCache(Duration = 86400, Location = ResponseCacheLocation.Any)]
    public IActionResult Pack(string id, int version)
    {
        if (version < 1 || id.Length > 64 ||
            !Regex.IsMatch(id, @"\A[a-z0-9][a-z0-9-]{0,63}\z", RegexOptions.CultureInvariant))
            return NotFound();

        var path = Path.Combine(PackRoot, $"{id}-{version}.json");
        return System.IO.File.Exists(path)
            ? PhysicalFile(path, "application/json; charset=utf-8")
            : NotFound();
    }
}