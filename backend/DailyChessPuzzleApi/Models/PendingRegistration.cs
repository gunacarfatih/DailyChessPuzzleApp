using System.ComponentModel.DataAnnotations;
using Microsoft.EntityFrameworkCore;

namespace DailyChessPuzzleApi.Models;

[Index(nameof(TicketHash), IsUnique = true)]
[Index(nameof(ExpiresAtUtc))]
[Index(nameof(Email))]
public sealed class PendingRegistration
{
    public int Id { get; set; }

    [Required, MaxLength(50)]
    public string Username { get; set; } = string.Empty;

    [Required, MaxLength(50)]
    public string FirstName { get; set; } = string.Empty;

    [Required, MaxLength(50)]
    public string LastName { get; set; } = string.Empty;

    [Required, MaxLength(254)]
    public string Email { get; set; } = string.Empty;

    [Required]
    public string PasswordHash { get; set; } = string.Empty;

    [Required, MaxLength(64)]
    public string TicketHash { get; set; } = string.Empty;

    [MaxLength(64)]
    public string? CodeHash { get; set; }

    public int FailedAttempts { get; set; }

    public int ResendCount { get; set; }

    public DateTime CreatedAtUtc { get; set; }

    public DateTime ExpiresAtUtc { get; set; }

    public DateTime CodeExpiresAtUtc { get; set; }

    public DateTime LastCodeSentAtUtc { get; set; }
}