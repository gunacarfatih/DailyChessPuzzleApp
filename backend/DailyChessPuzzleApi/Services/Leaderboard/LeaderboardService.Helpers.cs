using System.Globalization;
using System.Security.Cryptography;
using System.Text;

using DailyChessPuzzleApi.Data;
using DailyChessPuzzleApi.DTOs;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Settings;

using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace DailyChessPuzzleApi.Services
{
    public partial class LeaderboardService
    {
        private static int? ParseUserId(string clientId)
        {
            const string prefix = "user:";

            if (!clientId.StartsWith(
                    prefix,
                    StringComparison.Ordinal))
            {
                return null;
            }

            return int.TryParse(
                clientId[prefix.Length..],
                out int userId) && userId > 0
                    ? userId
                    : null;
        }

        private static string? ValidateCountry(string? country)
        {
            if (string.IsNullOrWhiteSpace(country))
            {
                return null;
            }

            country = country.Trim().ToUpperInvariant();

            if (country.Length != 2)
            {
                throw new ArgumentException(
                    "Country must be a valid ISO 3166-1 alpha-2 country code.");
            }

            try
            {
                _ = new RegionInfo(country);
            }
            catch (ArgumentException)
            {
                throw new ArgumentException(
                    "Country must be a valid ISO 3166-1 alpha-2 country code.");
            }

            return country;
        }
    }
}
