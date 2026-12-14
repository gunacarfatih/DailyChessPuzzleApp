using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs.Social;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Settings;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services.Social;

public sealed class SocialUserDirectory(
    ApplicationDbContext context,
    SocialUserMapper mapper,
    IOptions<SocialSettings> options)
{
    public async Task<SocialPage<SocialUserDto>> SearchAsync(
        int userId,
        string? search,
        int page = 1,
        int pageSize = 20,
        CancellationToken cancellationToken = default)
    {
        SocialPagination.Validate(
            page,
            pageSize,
            options.Value.MaximumSearchPageSize);

        search = search?.Trim();

        if (string.IsNullOrWhiteSpace(search) ||
            search.Length < 3 ||
            search.Length > 64)
        {
            throw new AppException(
                400, "INVALID_SOCIAL_SEARCH");
        }

        var normalized = search.ToLowerInvariant();

        var users = await context.Users
            .AsNoTracking()
            .Where(x =>
                x.Id != userId &&
                x.EmailVerified &&
                x.NormalizedUsername.StartsWith(normalized))
            .Where(x =>
                !context.UserBlocks.Any(b =>
                    (b.BlockerId == userId &&
                     b.BlockedUserId == x.Id)
                    ||
                    (b.BlockerId == x.Id &&
                     b.BlockedUserId == userId)))
            .OrderBy(x => x.NormalizedUsername == normalized
                ? 0 : 1)
            .ThenBy(x => x.NormalizedUsername)
            .ThenBy(x => x.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize + 1)
            .Select(x => new
            {
                x.Id,
                x.Username,
                x.CountryCode
            })
            .ToListAsync(cancellationToken);

        var items = users
            .Select(x => mapper.Map(
                x.Id, x.Username, x.CountryCode))
            .ToList();

        return SocialPagination.Create(
            items, page, pageSize);
    }

    public async Task<int> ResolveUsernameAsync(
        string? username,
        CancellationToken cancellationToken = default)
    {
        username = username?.Trim();

        if (string.IsNullOrWhiteSpace(username) ||
            username.Length > 64)
        {
            throw new AppException(
                400, "INVALID_SOCIAL_USERNAME");
        }

        var normalized = username.ToLowerInvariant();

        var userId = await context.Users
            .AsNoTracking()
            .Where(x =>
                x.EmailVerified &&
                x.NormalizedUsername == normalized)
            .Select(x => (int?)x.Id)
            .SingleOrDefaultAsync(cancellationToken);

        return userId ?? throw new AppException(
            404, "SOCIAL_USER_NOT_FOUND");
    }
}