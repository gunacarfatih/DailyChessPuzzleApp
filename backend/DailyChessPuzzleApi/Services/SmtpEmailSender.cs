using System.Net;
using System.Net.Mail;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Services.Interfaces;

namespace DailyChessPuzzleApi.Services;

public sealed class SmtpEmailSender(
    IConfiguration configuration,
    ILogger<SmtpEmailSender> logger) : IEmailSender
{
    public void EnsureConfigured()
    {
        if (string.IsNullOrWhiteSpace(configuration["Email:Smtp:Host"]) ||
            string.IsNullOrWhiteSpace(configuration["Email:Smtp:FromEmail"]))
        {
            throw new AppException(503, "EMAIL_DELIVERY_NOT_CONFIGURED");
        }
    }

    public Task SendVerificationCodeAsync(
        string email,
        string code,
        CancellationToken cancellationToken)
    {
        return SendEmailAsync(
            email,
            "Daily Chess Puzzle e-posta doğrulama kodu",
            $"E-posta doğrulama kodunuz: {code}\n\n" +
            "Kod 15 dakika içinde geçerliliğini yitirir.",
            "verification",
            cancellationToken);
    }

    public Task SendPasswordResetCodeAsync(
        string email,
        string code,
        CancellationToken cancellationToken)
    {
        return SendEmailAsync(
            email,
            "Daily Chess Puzzle şifre sıfırlama kodu",
            $"Şifre sıfırlama kodunuz: {code}\n\n" +
            "Kod 15 dakika içinde geçerliliğini yitirir. " +
            "Bu isteği siz yapmadıysanız e-postayı yok sayabilirsiniz.",
            "password reset",
            cancellationToken);
    }

    public Task SendAccountDeletionCodeAsync(
        string email,
        string code,
        CancellationToken cancellationToken)
    {
        return SendEmailAsync(
            email,
            "Checkrix - Hesap silme doğrulama kodu",
            $"Hesap silme doğrulama kodunuz: {code}\n\n" +
            "Kodunuz 5 dakika boyunca geçerlidir.\n\n" +
            "Hesabınızın silinmesi geri alınamaz.\n\n" +
            "Bu isteği siz yapmadıysanız e-postayı yok sayabilirsiniz. " +
            "Doğrulama kodunuzu kimseyle paylaşmayın.",
            "account deletion",
            cancellationToken);
    }

    private async Task SendEmailAsync(
        string email,
        string subject,
        string body,
        string emailType,
        CancellationToken cancellationToken)
    {
        EnsureConfigured();

        var host = configuration["Email:Smtp:Host"]!;

        var port = int.TryParse(
            configuration["Email:Smtp:Port"],
            out var configuredPort)
                ? configuredPort
                : 587;

        var fromEmail = configuration["Email:Smtp:FromEmail"]!;

        var fromName = configuration["Email:Smtp:FromName"]
            ?? "Daily Chess Puzzle";

        var username = configuration["Email:Smtp:Username"];
        var password = configuration["Email:Smtp:Password"];

        using var message = new MailMessage
        {
            From = new MailAddress(fromEmail, fromName),
            Subject = subject,
            Body = body,
            IsBodyHtml = false
        };

        message.To.Add(email);

        using var client = new SmtpClient(host, port)
        {
            EnableSsl = bool.TryParse(
                configuration["Email:Smtp:EnableSsl"],
                out var enableSsl)
                    ? enableSsl
                    : true,

            DeliveryMethod = SmtpDeliveryMethod.Network
        };

        if (!string.IsNullOrWhiteSpace(username))
        {
            client.Credentials =
                new NetworkCredential(username, password);
        }

        try
        {
            await client.SendMailAsync(
                message,
                cancellationToken);
        }
        catch (OperationCanceledException)
        {
            throw;
        }
        catch (Exception exception)
        {
            logger.LogError(
                exception,
                "SMTP {EmailType} email delivery failed.",
                emailType);

            throw;
        }
    }
}