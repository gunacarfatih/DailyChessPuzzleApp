using System.Data.Common;
using Microsoft.EntityFrameworkCore.Diagnostics;
using DailyChessPuzzleApi.Exceptions;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services.Interfaces;
using Google.Apis.Auth;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class AccountDeletionOtpIntegrationTests
{
    private const string Password = "a-strong-password";

    // --------------------------------------------------
    // AUTHORIZATION
    // --------------------------------------------------

    [PostgresFact]
    public async Task Anonymous_code_request_is_rejected()
    {
        await using var database =
            await PostgresTestDatabase.CreateMigratedAsync();

        using var factory =
            new TestWebApplicationFactory(database);

        using var client = factory.CreateClient();

        using var response = await RequestCodeAsync(client, null);

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            response.StatusCode);
    }

    [PostgresFact]
    public async Task Password_account_cannot_request_deletion_code()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        await using (var context = env.Database.CreateContext())
        {
            var user = await context.Users.SingleAsync(
                x => x.Id == login.UserId);

            user.PasswordHash = new PasswordHasher<User>()
                .HashPassword(user, Password);

            await context.SaveChangesAsync();
        }

        using var response = await RequestCodeAsync(
            env.Client,
            login.AccessToken);

        await AssertErrorAsync(
            response,
            HttpStatusCode.BadRequest,
            "CURRENT_PASSWORD_REQUIRED");

        Assert.Empty(env.EmailSender.Messages);
    }

    [PostgresFact]
    public async Task Unverified_email_cannot_receive_deletion_code()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        await using (var context = env.Database.CreateContext())
        {
            var user = await context.Users.SingleAsync(
                x => x.Id == login.UserId);

            user.EmailVerified = false;

            await context.SaveChangesAsync();
        }

        using var response = await RequestCodeAsync(
            env.Client,
            login.AccessToken);

        await AssertErrorAsync(
            response,
            HttpStatusCode.Forbidden,
            "EMAIL_VERIFICATION_REQUIRED");

        Assert.Empty(env.EmailSender.Messages);
    }

    // --------------------------------------------------
    // CODE GENERATION
    // --------------------------------------------------

    [PostgresFact]
    public async Task Code_is_sent_to_registered_email()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        await env.SendCodeAsync(login);

        var message = Assert.Single(env.EmailSender.Messages);

        Assert.Equal("owner@example.test", message.Email);
    }

    [PostgresFact]
    public async Task Generated_code_contains_exactly_six_digits()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        var code = await env.SendCodeAsync(login);

        Assert.Matches("^[0-9]{6}$", code);
    }

    [PostgresFact]
    public async Task Code_is_stored_as_hash_not_plain_text()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        var code = await env.SendCodeAsync(login);

        var user = await env.ReadUserAsync(login.UserId);

        Assert.NotNull(user.AccountDeletionCodeHash);

        Assert.NotEqual(
            code,
            user.AccountDeletionCodeHash);

        Assert.Matches(
            "^[A-Fa-f0-9]{64}$",
            user.AccountDeletionCodeHash!);
    }

    [PostgresFact]
    public async Task Code_expires_after_five_minutes()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        await env.SendCodeAsync(login);

        var user = await env.ReadUserAsync(login.UserId);

        Assert.NotNull(user.AccountDeletionCodeSentAtUtc);
        Assert.NotNull(user.AccountDeletionCodeExpiresAtUtc);

        Assert.Equal(
            TimeSpan.FromMinutes(5),
            user.AccountDeletionCodeExpiresAtUtc!.Value -
            user.AccountDeletionCodeSentAtUtc!.Value);

        Assert.Equal(0, user.AccountDeletionFailedAttempts);
    }

    // --------------------------------------------------
    // RESEND COOLDOWN
    // --------------------------------------------------

    [PostgresFact]
    public async Task Immediate_resend_is_rejected()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        await env.SendCodeAsync(login);

        using var response = await RequestCodeAsync(
            env.Client,
            login.AccessToken);

        await AssertErrorAsync(
            response,
            HttpStatusCode.TooManyRequests,
            "ACCOUNT_DELETION_CODE_COOLDOWN");

        Assert.Single(env.EmailSender.Messages);
    }

    // --------------------------------------------------
    // INVALID CODE
    // --------------------------------------------------

    [PostgresFact]
    public async Task Wrong_code_increments_failed_attempts()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        var code = await env.SendCodeAsync(login);

        using var response = await DeleteAsync(
            env.Client,
            login.AccessToken,
            DifferentCode(code));

        await AssertErrorAsync(
            response,
            HttpStatusCode.BadRequest,
            "ACCOUNT_DELETION_CODE_INVALID");

        var user = await env.ReadUserAsync(login.UserId);

        Assert.Equal(1, user.AccountDeletionFailedAttempts);
        Assert.NotNull(user.AccountDeletionCodeHash);
    }

    [PostgresFact]
    public async Task Five_wrong_attempts_invalidate_code()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        var code = await env.SendCodeAsync(login);

        for (var i = 0; i < 5; i++)
        {
            using var response = await DeleteAsync(
                env.Client,
                login.AccessToken,
                DifferentCode(code));

            await AssertErrorAsync(
                response,
                HttpStatusCode.BadRequest,
                "ACCOUNT_DELETION_CODE_INVALID");
        }

        var user = await env.ReadUserAsync(login.UserId);

        Assert.Equal(5, user.AccountDeletionFailedAttempts);
        Assert.Null(user.AccountDeletionCodeHash);
        Assert.NotNull(user.AccountDeletionCodeExpiresAtUtc);

        await env.MoveSentTimeBackAsync(login.UserId);

        using var resend = await RequestCodeAsync(
            env.Client,
            login.AccessToken);

        await AssertErrorAsync(
            resend,
            HttpStatusCode.TooManyRequests,
            "ACCOUNT_DELETION_CODE_ATTEMPT_LIMIT");

        Assert.Single(env.EmailSender.Messages);

        // Servis seviyesinde de doğru kodun artık
        // kabul edilmediğini doğrula.
        await using var scope =
            env.Factory.Services.CreateAsyncScope();

        var service = scope.ServiceProvider
            .GetRequiredService<IAuthService>();

        var exception = await Assert.ThrowsAsync<
            DailyChessPuzzleApi.Exceptions.AppException>(
            () => service.DeleteAccountAsync(
                login.UserId,
                new DeleteAccountRequest
                {
                    VerificationCode = code
                },
                CancellationToken.None));

        Assert.Equal(
            "ACCOUNT_DELETION_CODE_ATTEMPT_LIMIT",
            exception.ErrorCode);
    }

    [PostgresFact]
    public async Task Expired_code_cannot_delete_account()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        var code = await env.SendCodeAsync(login);

        await using (var context = env.Database.CreateContext())
        {
            var user = await context.Users.SingleAsync(
                x => x.Id == login.UserId);

            user.AccountDeletionCodeExpiresAtUtc =
                DateTime.UtcNow.AddSeconds(-1);

            await context.SaveChangesAsync();
        }

        using var response = await DeleteAsync(
            env.Client,
            login.AccessToken,
            code);

        await AssertErrorAsync(
            response,
            HttpStatusCode.BadRequest,
            "ACCOUNT_DELETION_CODE_INVALID");

        var remaining = await env.ReadUserAsync(login.UserId);

        Assert.Equal(0, remaining.AccountDeletionFailedAttempts);
    }

    // --------------------------------------------------
    // CODE REPLACEMENT
    // --------------------------------------------------

    [PostgresFact]
    public async Task Resend_replaces_previous_code()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        var oldCode = await env.SendCodeAsync(login);

        await env.MoveSentTimeBackAsync(login.UserId);

        var newCode = await env.SendCodeAsync(login);

        // Rastgele üretilen iki OTP nadiren aynı olabilir.
        // Bu durumda eski kodun reddedilmesi beklenemez.
        if (oldCode != newCode)
        {
            using var rejected = await DeleteAsync(
                env.Client,
                login.AccessToken,
                oldCode);

            await AssertErrorAsync(
                rejected,
                HttpStatusCode.BadRequest,
                "ACCOUNT_DELETION_CODE_INVALID");
        }

        using var accepted = await DeleteAsync(
            env.Client,
            login.AccessToken,
            newCode);

        Assert.Equal(HttpStatusCode.OK, accepted.StatusCode);

        Assert.Equal(2, env.EmailSender.Messages.Count);
    }

    [PostgresFact]
    public async Task Resend_preserves_failed_attempt_count()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        var code = await env.SendCodeAsync(login);

        for (var i = 0; i < 2; i++)
        {
            using var response = await DeleteAsync(
                env.Client,
                login.AccessToken,
                DifferentCode(code));

            await AssertErrorAsync(
                response,
                HttpStatusCode.BadRequest,
                "ACCOUNT_DELETION_CODE_INVALID");
        }

        await env.MoveSentTimeBackAsync(login.UserId);

        await env.SendCodeAsync(login);

        var user = await env.ReadUserAsync(login.UserId);

        Assert.Equal(2, user.AccountDeletionFailedAttempts);
        Assert.NotNull(user.AccountDeletionCodeHash);
    }

    [PostgresFact]
    public async Task Code_hash_is_bound_to_user_identity()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var owner = await env.LoginAsync("owner");
        var other = await env.LoginAsync("other");

        var ownerCode = await env.SendCodeAsync(owner);

        await env.SendCodeAsync(other);

        // Diğer kullanıcıya aynı hash aktarılsa bile
        // kimlik ve e-posta farklı olduğu için
        // doğrulama başarılı olmamalıdır.
        await using (var context = env.Database.CreateContext())
        {
            var ownerUser = await context.Users.SingleAsync(
                x => x.Id == owner.UserId);

            var otherUser = await context.Users.SingleAsync(
                x => x.Id == other.UserId);

            otherUser.AccountDeletionCodeHash =
                ownerUser.AccountDeletionCodeHash;

            await context.SaveChangesAsync();
        }

        using var response = await DeleteAsync(
            env.Client,
            other.AccessToken,
            ownerCode);

        await AssertErrorAsync(
            response,
            HttpStatusCode.BadRequest,
            "ACCOUNT_DELETION_CODE_INVALID");

        await env.ReadUserAsync(owner.UserId);
        await env.ReadUserAsync(other.UserId);
    }

    // --------------------------------------------------
    // SUCCESSFUL DELETION
    // --------------------------------------------------

    [PostgresFact]
    public async Task Correct_code_deletes_only_target_account()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var owner = await env.LoginAsync("owner");
        var other = await env.LoginAsync("other");

        var code = await env.SendCodeAsync(owner);

        using var response = await DeleteAsync(
            env.Client,
            owner.AccessToken,
            code);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);

        await using var context = env.Database.CreateContext();

        Assert.False(await context.Users.AnyAsync(
            x => x.Id == owner.UserId));

        Assert.True(await context.Users.AnyAsync(
            x => x.Id == other.UserId));
    }

    [PostgresFact]
    public async Task Successful_deletion_revokes_access_and_refresh_tokens()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        var code = await env.SendCodeAsync(login);

        using var deleted = await DeleteAsync(
            env.Client,
            login.AccessToken,
            code);

        Assert.Equal(HttpStatusCode.OK, deleted.StatusCode);

        using var staleAccess = await RequestCodeAsync(
            env.Client,
            login.AccessToken);

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            staleAccess.StatusCode);

        using var staleRefresh = await env.Client.PostAsJsonAsync(
            "/api/auth/refresh",
            new { refreshToken = login.RefreshToken });

        Assert.Equal(
            HttpStatusCode.Unauthorized,
            staleRefresh.StatusCode);

        await using var context = env.Database.CreateContext();

        Assert.False(await context.RefreshTokens.AnyAsync(
            x => x.UserId == login.UserId));
    }

    // --------------------------------------------------
    // CONCURRENT DELETION
    // --------------------------------------------------

    [PostgresFact]
    public async Task Concurrent_code_deletion_preserves_integrity()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var owner = await env.LoginAsync("owner");
        var other = await env.LoginAsync("other");

        var code = await env.SendCodeAsync(owner);

        var responses = await Task.WhenAll(
            DeleteAsync(
                env.Client,
                owner.AccessToken,
                code),
            DeleteAsync(
                env.Client,
                owner.AccessToken,
                code))
            .WaitAsync(TimeSpan.FromSeconds(40));

        try
        {
            Assert.Contains(
                responses,
                x => x.StatusCode == HttpStatusCode.OK);

            Assert.All(responses, response =>
                Assert.True(
                    response.StatusCode is
                        HttpStatusCode.OK or
                        HttpStatusCode.Unauthorized));

            await using var context =
                env.Database.CreateContext();

            Assert.False(await context.Users.AnyAsync(
                x => x.Id == owner.UserId));

            Assert.False(await context.RefreshTokens.AnyAsync(
                x => x.UserId == owner.UserId));

            Assert.True(await context.Users.AnyAsync(
                x => x.Id == other.UserId));
        }
        finally
        {
            foreach (var response in responses)
                response.Dispose();
        }
    }

    // --------------------------------------------------
    // RATE LIMITING
    // --------------------------------------------------

    [PostgresFact]
    public async Task Code_request_rate_limit_is_independent_of_deletion()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var owner = await env.LoginAsync("owner");
        var other = await env.LoginAsync("other");

        string? latestCode = null;

        for (var i = 0; i < 5; i++)
        {
            if (i > 0)
                await env.MoveSentTimeBackAsync(owner.UserId);

            latestCode = await env.SendCodeAsync(owner);
        }

        await env.MoveSentTimeBackAsync(owner.UserId);

        using var limited = await RequestCodeAsync(
            env.Client,
            owner.AccessToken);

        Assert.Equal(
            HttpStatusCode.TooManyRequests,
            limited.StatusCode);

        Assert.Equal(5, env.EmailSender.Messages.Count);

        // Başka kullanıcının limiti etkilenmemeli.
        await env.SendCodeAsync(other);

        Assert.Equal(6, env.EmailSender.Messages.Count);

        // Kod isteme limiti dolmuş olsa bile
        // hesap silme endpoint'i çalışabilmeli.
        using var deleted = await DeleteAsync(
            env.Client,
            owner.AccessToken,
            latestCode!);

        Assert.Equal(HttpStatusCode.OK, deleted.StatusCode);
    }

    // --------------------------------------------------
    // HTTP HELPERS
    // --------------------------------------------------

    [PostgresFact]
    public async Task Google_only_otp_deletion_is_independent_of_password_lockout()
    {
        await using var env =
            await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        Assert.False(login.HasPassword);

        await using (var context = env.Database.CreateContext())
        {
            var user = await context.Users.SingleAsync(
                x => x.Id == login.UserId);

            user.AccountDeletionPasswordFailedAttempts = 5;

            user.AccountDeletionPasswordLockedUntilUtc =
                DateTime.UtcNow.AddMinutes(30);

            await context.SaveChangesAsync();
        }

        var code = await env.SendCodeAsync(login);

        using var rejected = await DeleteAsync(
            env.Client,
            login.AccessToken,
            DifferentCode(code));

        await AssertErrorAsync(
            rejected,
            HttpStatusCode.BadRequest,
            "ACCOUNT_DELETION_CODE_INVALID");

        var remaining = await env.ReadUserAsync(login.UserId);

        Assert.Equal(1, remaining.AccountDeletionFailedAttempts);

        Assert.Equal(
            5,
            remaining.AccountDeletionPasswordFailedAttempts);

        using var deleted = await DeleteAsync(
            env.Client,
            login.AccessToken,
            code);

        Assert.Equal(HttpStatusCode.OK, deleted.StatusCode);

        await using var verificationContext =
            env.Database.CreateContext();

        Assert.False(await verificationContext.Users
            .AnyAsync(x => x.Id == login.UserId));
    }


    // --------------------------------------------------
    // SMTP FAILURE RECOVERY
    // --------------------------------------------------

    [PostgresFact]
    public async Task Smtp_failure_clears_code_hash()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        FailSmtp(env);

        using var response = await RequestCodeAsync(
            env.Client, login.AccessToken);

        await AssertErrorAsync(
            response,
            HttpStatusCode.ServiceUnavailable,
            "EMAIL_DELIVERY_FAILED");

        var user = await env.ReadUserAsync(login.UserId);

        Assert.Null(user.AccountDeletionCodeHash);
        Assert.NotNull(user.AccountDeletionCodeExpiresAtUtc);
    }

    [PostgresFact]
    public async Task Smtp_failure_clears_resend_cooldown()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        FailSmtp(env);

        using var response = await RequestCodeAsync(
            env.Client, login.AccessToken);

        await AssertErrorAsync(
            response,
            HttpStatusCode.ServiceUnavailable,
            "EMAIL_DELIVERY_FAILED");

        var user = await env.ReadUserAsync(login.UserId);

        Assert.Null(user.AccountDeletionCodeSentAtUtc);
    }

    [PostgresFact]
    public async Task Code_can_be_requested_immediately_after_smtp_failure()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        FailSmtp(env);

        using var failed = await RequestCodeAsync(
            env.Client, login.AccessToken);

        await AssertErrorAsync(
            failed,
            HttpStatusCode.ServiceUnavailable,
            "EMAIL_DELIVERY_FAILED");

        env.EmailSender.OnSend = null;

        var code = await env.SendCodeAsync(login);

        Assert.Matches("^[0-9]{6}$", code);

        using var deleted = await DeleteAsync(
            env.Client, login.AccessToken, code);

        Assert.Equal(HttpStatusCode.OK, deleted.StatusCode);
    }

    [PostgresFact]
    public async Task Failed_delivery_code_cannot_delete_account()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        FailSmtp(env);

        using var failed = await RequestCodeAsync(
            env.Client, login.AccessToken);

        await AssertErrorAsync(
            failed,
            HttpStatusCode.ServiceUnavailable,
            "EMAIL_DELIVERY_FAILED");

        var code = Assert.Single(env.EmailSender.Messages).Code;

        using var rejected = await DeleteAsync(
            env.Client, login.AccessToken, code);

        await AssertErrorAsync(
            rejected,
            HttpStatusCode.BadRequest,
            "ACCOUNT_DELETION_CODE_INVALID");

        await env.ReadUserAsync(login.UserId);
    }

    [PostgresFact]
    public async Task Smtp_failure_preserves_failed_attempt_counter()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        var code = await env.SendCodeAsync(login);

        for (var i = 0; i < 2; i++)
        {
            using var rejected = await DeleteAsync(
                env.Client,
                login.AccessToken,
                DifferentCode(code));

            await AssertErrorAsync(
                rejected,
                HttpStatusCode.BadRequest,
                "ACCOUNT_DELETION_CODE_INVALID");
        }

        await env.MoveSentTimeBackAsync(login.UserId);

        FailSmtp(env);

        using var failed = await RequestCodeAsync(
            env.Client, login.AccessToken);

        await AssertErrorAsync(
            failed,
            HttpStatusCode.ServiceUnavailable,
            "EMAIL_DELIVERY_FAILED");

        var user = await env.ReadUserAsync(login.UserId);

        Assert.Equal(2, user.AccountDeletionFailedAttempts);
        Assert.Null(user.AccountDeletionCodeHash);
        Assert.NotNull(user.AccountDeletionCodeExpiresAtUtc);

        env.EmailSender.OnSend = null;

        await env.SendCodeAsync(login);

        user = await env.ReadUserAsync(login.UserId);

        Assert.Equal(2, user.AccountDeletionFailedAttempts);
    }

    [PostgresFact]
    public async Task Smtp_failure_cannot_reset_five_attempt_limit()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        var code = await env.SendCodeAsync(login);

        for (var i = 0; i < 4; i++)
        {
            using var rejected = await DeleteAsync(
                env.Client,
                login.AccessToken,
                DifferentCode(code));

            await AssertErrorAsync(
                rejected,
                HttpStatusCode.BadRequest,
                "ACCOUNT_DELETION_CODE_INVALID");
        }

        await env.MoveSentTimeBackAsync(login.UserId);

        FailSmtp(env);

        using var failed = await RequestCodeAsync(
            env.Client, login.AccessToken);

        await AssertErrorAsync(
            failed,
            HttpStatusCode.ServiceUnavailable,
            "EMAIL_DELIVERY_FAILED");

        env.EmailSender.OnSend = null;

        var newCode = await env.SendCodeAsync(login);

        using var fifth = await DeleteAsync(
            env.Client,
            login.AccessToken,
            DifferentCode(newCode));

        await AssertErrorAsync(
            fifth,
            HttpStatusCode.BadRequest,
            "ACCOUNT_DELETION_CODE_INVALID");

        var user = await env.ReadUserAsync(login.UserId);

        Assert.Equal(5, user.AccountDeletionFailedAttempts);
        Assert.Null(user.AccountDeletionCodeHash);

        await env.MoveSentTimeBackAsync(login.UserId);

        using var limited = await RequestCodeAsync(
            env.Client, login.AccessToken);

        await AssertErrorAsync(
            limited,
            HttpStatusCode.TooManyRequests,
            "ACCOUNT_DELETION_CODE_ATTEMPT_LIMIT");
    }

    [PostgresFact]
    public async Task Old_smtp_failure_does_not_invalidate_newer_code()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        var entered = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);

        var release = new TaskCompletionSource<bool>(
            TaskCreationOptions.RunContinuationsAsynchronously);

        env.EmailSender.OnSend = async cancellationToken =>
        {
            entered.TrySetResult(true);

            await release.Task.WaitAsync(cancellationToken);

            throw new InvalidOperationException(
                "Simulated delayed SMTP failure.");
        };

        var firstRequest = RequestCodeAsync(
            env.Client, login.AccessToken);

        User? newer = null;
        string? newCode = null;

        try
        {
            await entered.Task.WaitAsync(
                TimeSpan.FromSeconds(20));

            await env.MoveSentTimeBackAsync(login.UserId);

            env.EmailSender.OnSend = null;

            newCode = await env.SendCodeAsync(login);

            newer = await env.ReadUserAsync(login.UserId);

            Assert.NotNull(newer.AccountDeletionCodeHash);
        }
        finally
        {
            release.TrySetResult(true);

            using var failed = await firstRequest.WaitAsync(
                TimeSpan.FromSeconds(30));

            await AssertErrorAsync(
                failed,
                HttpStatusCode.ServiceUnavailable,
                "EMAIL_DELIVERY_FAILED");
        }

        Assert.NotNull(newer);
        Assert.NotNull(newCode);

        var remaining = await env.ReadUserAsync(login.UserId);

        Assert.Equal(
            newer.AccountDeletionCodeHash,
            remaining.AccountDeletionCodeHash);

        Assert.Equal(
            newer.AccountDeletionCodeSentAtUtc,
            remaining.AccountDeletionCodeSentAtUtc);

        Assert.Equal(
            newer.AccountDeletionCodeExpiresAtUtc,
            remaining.AccountDeletionCodeExpiresAtUtc);

        using var deleted = await DeleteAsync(
            env.Client, login.AccessToken, newCode);

        Assert.Equal(HttpStatusCode.OK, deleted.StatusCode);
    }

    [PostgresFact]
    public async Task Cancelled_smtp_delivery_invalidates_code()
    {
        await using var env = await TestEnvironment.CreateAsync();

        var login = await env.LoginAsync();

        using var cancellation = new CancellationTokenSource();

        env.EmailSender.OnSend = token =>
        {
            cancellation.Cancel();

            return Task.FromCanceled(token);
        };

        await using var scope =
            env.Factory.Services.CreateAsyncScope();

        var service = scope.ServiceProvider
            .GetRequiredService<IAuthService>();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => service.RequestAccountDeletionCodeAsync(
                login.UserId,
                cancellation.Token));

        Assert.Single(env.EmailSender.Messages);

        var user = await env.ReadUserAsync(login.UserId);

        Assert.Null(user.AccountDeletionCodeHash);
        Assert.Null(user.AccountDeletionCodeSentAtUtc);
        Assert.NotNull(user.AccountDeletionCodeExpiresAtUtc);
    }

    [PostgresFact]
    public async Task Cleanup_failure_does_not_mask_smtp_error()
    {
        var interceptor = new CleanupFailureInterceptor();

        await using var env =
            await TestEnvironment.CreateAsync(interceptor);

        var login = await env.LoginAsync();

        env.EmailSender.OnSend = _ =>
        {
            interceptor.Armed = true;

            return Task.FromException(
                new InvalidOperationException(
                    "Simulated SMTP failure."));
        };

        using var response = await RequestCodeAsync(
            env.Client, login.AccessToken);

        await AssertErrorAsync(
            response,
            HttpStatusCode.ServiceUnavailable,
            "EMAIL_DELIVERY_FAILED");

        Assert.True(interceptor.Triggered);

        var user = await env.ReadUserAsync(login.UserId);

        // Temizleme basarisiz oldugunda mevcut OTP
        // ve guvenlik suresi korunmalidir.
        Assert.NotNull(user.AccountDeletionCodeHash);
        Assert.NotNull(user.AccountDeletionCodeSentAtUtc);
        Assert.NotNull(user.AccountDeletionCodeExpiresAtUtc);
    }

    private static void FailSmtp(TestEnvironment env)
    {
        env.EmailSender.OnSend = _ =>
            Task.FromException(
                new InvalidOperationException(
                    "Simulated SMTP failure."));
    }

    private sealed class CleanupFailureInterceptor
        : DbCommandInterceptor
    {
        public bool Armed { get; set; }

        public bool Triggered { get; private set; }

        public override ValueTask<InterceptionResult<int>>
            NonQueryExecutingAsync(
                DbCommand command,
                CommandEventData eventData,
                InterceptionResult<int> result,
                CancellationToken cancellationToken = default)
        {
            if (Armed &&
                command.CommandText.Contains(
                    "UPDATE", StringComparison.OrdinalIgnoreCase) &&
                command.CommandText.Contains(
                    "AccountDeletionCodeHash",
                    StringComparison.Ordinal))
            {
                Armed = false;
                Triggered = true;

                throw new InvalidOperationException(
                    "Simulated OTP cleanup database failure.");
            }

            return base.NonQueryExecutingAsync(
                command,
                eventData,
                result,
                cancellationToken);
        }
    }

    private static async Task<HttpResponseMessage> RequestCodeAsync(
        HttpClient client,
        string? token)
    {
        using var request = new HttpRequestMessage(
            HttpMethod.Post,
            "/api/auth/account/delete-code");

        if (token != null)
        {
            request.Headers.Authorization =
                new AuthenticationHeaderValue("Bearer", token);
        }

        return await client.SendAsync(request);
    }

    private static async Task<HttpResponseMessage> DeleteAsync(
        HttpClient client,
        string token,
        string code)
    {
        using var request = new HttpRequestMessage(
            HttpMethod.Delete,
            "/api/auth/account")
        {
            Content = JsonContent.Create(new
            {
                verificationCode = code
            })
        };

        request.Headers.Authorization =
            new AuthenticationHeaderValue("Bearer", token);

        return await client.SendAsync(request);
    }

    private static async Task AssertErrorAsync(
        HttpResponseMessage response,
        HttpStatusCode status,
        string code)
    {
        Assert.Equal(status, response.StatusCode);

        using var json = JsonDocument.Parse(
            await response.Content.ReadAsStringAsync());

        Assert.Equal(
            code,
            json.RootElement
                .GetProperty("errorCode")
                .GetString());
    }

    private static string DifferentCode(string code)
    {
        return code == "000000" ? "111111" : "000000";
    }

    // --------------------------------------------------
    // TEST EMAIL SENDER
    // --------------------------------------------------

    private sealed record EmailMessage(
        string Email,
        string Code);

    private sealed class RecordingEmailSender : IEmailSender
    {
        public List<EmailMessage> Messages { get; } = new();

        public Func<CancellationToken, Task>? OnSend { get; set; }

        public void EnsureConfigured()
        {
        }

        public Task SendVerificationCodeAsync(
            string email,
            string code,
            CancellationToken cancellationToken)
        {
            cancellationToken.ThrowIfCancellationRequested();

            return Task.CompletedTask;
        }

        public Task SendPasswordResetCodeAsync(
            string email,
            string code,
            CancellationToken cancellationToken)
        {
            cancellationToken.ThrowIfCancellationRequested();

            return Task.CompletedTask;
        }

        public Task SendAccountDeletionCodeAsync(
            string email,
            string code,
            CancellationToken cancellationToken)
        {
            cancellationToken.ThrowIfCancellationRequested();

            Messages.Add(new EmailMessage(email, code));

            return OnSend?.Invoke(cancellationToken)
                ?? Task.CompletedTask;
        }
    }

    // --------------------------------------------------
    // TEST GOOGLE VALIDATOR
    // --------------------------------------------------

    private sealed class FakeGoogleValidator : IGoogleTokenValidator
    {
        public Task<GoogleJsonWebSignature.Payload> ValidateAsync(
            string idToken,
            CancellationToken cancellationToken)
        {
            cancellationToken.ThrowIfCancellationRequested();

            return Task.FromResult(
                new GoogleJsonWebSignature.Payload
                {
                    Subject = $"google-{idToken}",
                    Email = $"{idToken}@example.test",
                    EmailVerified = true
                });
        }
    }

    // --------------------------------------------------
    // TEST ENVIRONMENT
    // --------------------------------------------------

    private sealed class TestEnvironment : IAsyncDisposable
    {
        private readonly TestWebApplicationFactory _rootFactory;

        public PostgresTestDatabase Database { get; }

        public WebApplicationFactory<
            Program> Factory
        { get; }

        public HttpClient Client { get; }

        public RecordingEmailSender EmailSender { get; }

        private TestEnvironment(
            PostgresTestDatabase database,
            params IInterceptor[] interceptors)
        {
            Database = database;

            EmailSender = new RecordingEmailSender();

            _rootFactory = new TestWebApplicationFactory(database, interceptors);

            Factory = _rootFactory.WithWebHostBuilder(builder =>
                builder.ConfigureTestServices(services =>
                {
                    services.RemoveAll<IEmailSender>();

                    services.AddSingleton<IEmailSender>(
                        EmailSender);

                    services.RemoveAll<IGoogleTokenValidator>();

                    services.AddSingleton<IGoogleTokenValidator>(
                        new FakeGoogleValidator());
                }));

            Client = Factory.CreateClient();
        }

        public static async Task<TestEnvironment> CreateAsync(
            params IInterceptor[] interceptors)
        {
            var database =
                await PostgresTestDatabase.CreateMigratedAsync();

            try
            {
                return new TestEnvironment(database, interceptors);
            }
            catch
            {
                await database.DisposeAsync();
                throw;
            }
        }

        public async Task<AuthResponse> LoginAsync(
            string subject = "owner")
        {
            await using var scope =
                Factory.Services.CreateAsyncScope();

            var service = scope.ServiceProvider
                .GetRequiredService<IAuthService>();

            var login = await service.GoogleLoginAsync(
                new GoogleLoginRequest
                {
                    IdToken = subject
                },
                CancellationToken.None);

            Assert.False(login.HasPassword);

            return login;
        }

        public async Task<string> SendCodeAsync(
            AuthResponse login)
        {
            var previousCount = EmailSender.Messages.Count;

            using var response = await RequestCodeAsync(
                Client,
                login.AccessToken);

            Assert.True(
                response.StatusCode == HttpStatusCode.OK,
                await response.Content.ReadAsStringAsync());

            Assert.Equal(
                previousCount + 1,
                EmailSender.Messages.Count);

            return EmailSender.Messages[^1].Code;
        }

        public async Task<User> ReadUserAsync(int userId)
        {
            await using var context = Database.CreateContext();

            return await context.Users
                .AsNoTracking()
                .SingleAsync(x => x.Id == userId);
        }

        public async Task MoveSentTimeBackAsync(int userId)
        {
            await using var context = Database.CreateContext();

            var user = await context.Users.SingleAsync(
                x => x.Id == userId);

            user.AccountDeletionCodeSentAtUtc =
                DateTime.UtcNow.AddSeconds(-61);

            await context.SaveChangesAsync();
        }

        public async ValueTask DisposeAsync()
        {
            Client.Dispose();

            await Factory.DisposeAsync();

            await _rootFactory.DisposeAsync();

            await Database.DisposeAsync();
        }
    }
}