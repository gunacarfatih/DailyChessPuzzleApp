using DailyChessPuzzleApi.Services.Security;
using Google.Apis.Auth;
using System.Globalization;
using System.IdentityModel.Tokens.Jwt;
using DailyChessPuzzleApi.Data;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using System.Text.RegularExpressions;
using DailyChessPuzzleApi.DTOs.Auth;
using DailyChessPuzzleApi.Exceptions;
using DailyChessPuzzleApi.Models;
using DailyChessPuzzleApi.Services;
using DailyChessPuzzleApi.Services.Interfaces;
using DailyChessPuzzleApi.Settings;
using Microsoft.AspNetCore.Identity;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Options;
using Xunit;

namespace DailyChessPuzzleApi.Tests;

[Collection("Postgres integration")]
public sealed class AuthServiceIntegrationTests
{
    [PostgresFact]
    public async Task Registration_verification_login_and_refresh_rotation_work_as_one_flow()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await using var context = database.CreateContext();

        var emailSender = new RecordingEmailSender();

        var jwtSettings = new JwtSettings
        {
            Secret = new string('s', 64),
            Issuer = "DailyChessPuzzleApi.Tests",
            Audience = "DailyChessPuzzleClient.Tests",
            ExpirationMinutes = 60
        };

        var configuration = new ConfigurationBuilder().Build();

        var service = new AuthService(
            context,
            new PasswordHasher<User>(),
            Options.Create(jwtSettings),
            configuration,
            emailSender,
            CreateOtpHashService());

        var registration = await service.RegisterAsync(
            new RegisterRequest
            {
                Username = "auth-integration",
                FirstName = "Auth",
                LastName = "Test",
                Email = "auth@example.test",
                Password = "a-strong-password",
                CountryCode = "tr"
            },
            CancellationToken.None);

        Assert.Equal("auth@example.test", registration.Email);

        Assert.True(registration.EmailVerificationRequired);
        Assert.False(string.IsNullOrWhiteSpace(
            registration.VerificationTicket));

        var code = Assert.IsType<string>(emailSender.LastCode);

        Assert.Matches("^[0-9]{6}$", code);
        Assert.Empty(await context.Users.ToListAsync());
        Assert.Empty(await context.RefreshTokens.ToListAsync());

        var pending = await context.PendingRegistrations
            .AsNoTracking()
            .SingleAsync();

        Assert.Equal("auth@example.test", pending.Email);
        Assert.NotEqual(code, pending.CodeHash);
        Assert.NotEqual(
            registration.VerificationTicket,
            pending.TicketHash);

        await Assert.ThrowsAsync<AppException>(
            () => service.LoginAsync(
                new LoginRequest
                {
                    Email = "auth@example.test",
                    Password = "a-strong-password"
                },
                CancellationToken.None));

        var verificationRequest =
            new RegistrationVerificationRequest
            {
                VerificationTicket =
                    registration.VerificationTicket,
                Code = code
            };

        await service.VerifyRegistrationAsync(
            verificationRequest,
            CancellationToken.None);

        context.ChangeTracker.Clear();

        var verifiedUser = await context.Users.SingleAsync();

        Assert.True(verifiedUser.EmailVerified);
        Assert.Null(verifiedUser.EmailVerificationCodeHash);
        Assert.Null(verifiedUser.EmailVerificationCodeExpiresAtUtc);
        Assert.Equal(0, verifiedUser.EmailVerificationFailedAttempts);
        Assert.Empty(await context.PendingRegistrations.ToListAsync());
        Assert.Empty(await context.RefreshTokens.ToListAsync());

        await Assert.ThrowsAsync<AppException>(
            () => service.VerifyRegistrationAsync(
                verificationRequest,
                CancellationToken.None));

        var login = await service.LoginAsync(
            new LoginRequest
            {
                Email = "auth@example.test",
                Password = "a-strong-password"
            },
            CancellationToken.None);

        Assert.Equal(verifiedUser.Id, login.UserId);
        Assert.True(login.EmailVerified);
        Assert.Null(login.CountryCode);

        Assert.False(string.IsNullOrWhiteSpace(login.AccessToken));
        Assert.False(string.IsNullOrWhiteSpace(login.RefreshToken));

        // Refresh response güncel doğrulama durumunu taşımalı.
        var refresh = await service.RefreshAsync(
            new RefreshTokenRequest
            {
                RefreshToken = login.RefreshToken
            },
            CancellationToken.None);

        Assert.True(refresh.EmailVerified);
        Assert.Equal(login.UserId, refresh.UserId);

        Assert.NotEqual(
            login.RefreshToken,
            refresh.RefreshToken);

        Assert.Equal(
            2,
            await context.RefreshTokens.CountAsync());

        context.ChangeTracker.Clear();

        // Kullanılmış refresh token tekrar kullanılamamalı.
        var replayedRefresh = await Assert.ThrowsAsync<AppException>(
            () => service.RefreshAsync(
                new RefreshTokenRequest
                {
                    RefreshToken = login.RefreshToken
                },
                CancellationToken.None));

        Assert.Equal(
            "REFRESH_TOKEN_REUSE_DETECTED",
            replayedRefresh.ErrorCode);

        Assert.Equal(
            0,
            await context.RefreshTokens.CountAsync(
                token => token.RevokedAtUtc == null));

        context.ChangeTracker.Clear();

        var revokedRefresh = await Assert.ThrowsAsync<AppException>(
            () => service.RefreshAsync(
                new RefreshTokenRequest
                {
                    RefreshToken = refresh.RefreshToken
                },
                CancellationToken.None));

        Assert.Equal(
            "INVALID_REFRESH_TOKEN",
            revokedRefresh.ErrorCode);
    }


    private const string TestEmail = "race@example.test";
    private const string Password = "a-strong-password";
    private const string NewPassword = "another-strong-password";

    [PostgresFact]
    public async Task Concurrent_refresh_reuse_revokes_the_family()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var login = await SeedLoginAsync(database);
        var results = await RaceAsync(
            () => TryRefreshAsync(database, login.RefreshToken),
            () => TryRefreshAsync(database, login.RefreshToken));
        var responses = new[] { results.First, results.Second };
        Assert.Single(responses, x => x.Response != null);
        Assert.Single(responses, x => x.Error == "REFRESH_TOKEN_REUSE_DETECTED");
        await using var context = database.CreateContext();
        Assert.Equal(2, await context.RefreshTokens.CountAsync());
        Assert.Equal(0, await context.RefreshTokens.CountAsync(x => x.RevokedAtUtc == null));
        Assert.Equal(1, (await context.Users.SingleAsync()).TokenVersion);
    }

    [PostgresFact]
    public async Task Different_token_families_can_refresh_independently()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var first = await SeedLoginAsync(database);
        var second = await LoginAsync(database);
        var results = await RaceAsync(
            () => TryRefreshAsync(database, first.RefreshToken),
            () => TryRefreshAsync(database, second.RefreshToken));
        Assert.NotNull(results.First.Response);
        Assert.NotNull(results.Second.Response);
        await using var context = database.CreateContext();
        var tokens = await context.RefreshTokens.AsNoTracking().ToListAsync();
        Assert.Equal(4, tokens.Count);
        Assert.Equal(2, tokens.Select(x => x.FamilyId).Distinct().Count());
        Assert.All(tokens.GroupBy(x => x.FamilyId), family =>
            Assert.Single(family, x => x.RevokedAtUtc == null));
    }

    [PostgresFact]
    public async Task Logout_with_rotated_token_revokes_only_its_family()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var first = await SeedLoginAsync(database);
        var other = await LoginAsync(database);
        var rotated = await TryRefreshAsync(database, first.RefreshToken);
        Assert.NotNull(rotated.Response);
        await LogoutAsync(database, first.RefreshToken);
        await AssertActiveCountAsync(database, 1);
        var rejected = await TryRefreshAsync(database, rotated.Response!.RefreshToken);
        Assert.Equal("INVALID_REFRESH_TOKEN", rejected.Error);
        Assert.NotNull((await TryRefreshAsync(database, other.RefreshToken)).Response);
    }

    [PostgresFact]
    public async Task Concurrent_refresh_and_logout_leave_no_active_family_token()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var login = await SeedLoginAsync(database);
        var results = await RaceAsync(
            () => TryRefreshAsync(database, login.RefreshToken),
            async () => { await LogoutAsync(database, login.RefreshToken); return true; });
        Assert.True(results.Second);
        Assert.True(results.First.Response != null || results.First.Error == "INVALID_REFRESH_TOKEN");
        await AssertActiveCountAsync(database, 0);
    }

    [PostgresFact]
    public async Task Password_change_revokes_all_refresh_families()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var first = await SeedLoginAsync(database);
        var second = await LoginAsync(database);
        await ChangePasswordAsync(database, first.UserId);
        await AssertActiveCountAsync(database, 0);
        Assert.Equal("INVALID_REFRESH_TOKEN", (await TryRefreshAsync(database, first.RefreshToken)).Error);
        Assert.Equal("INVALID_REFRESH_TOKEN", (await TryRefreshAsync(database, second.RefreshToken)).Error);
        Assert.NotNull(await LoginAsync(database, NewPassword));
    }

    [PostgresFact]
    public async Task Concurrent_refresh_and_password_change_leave_no_active_old_session()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var login = await SeedLoginAsync(database);
        var results = await RaceAsync(
            () => TryRefreshAsync(database, login.RefreshToken),
            async () => { await ChangePasswordAsync(database, login.UserId); return true; });
        Assert.True(results.Second);
        Assert.True(results.First.Response != null || results.First.Error == "INVALID_REFRESH_TOKEN");
        await AssertActiveCountAsync(database, 0);
        await using var context = database.CreateContext();
        Assert.Equal(1, (await context.Users.SingleAsync()).TokenVersion);
    }

    [PostgresFact]
    public async Task Concurrent_reuse_in_two_families_increments_version_twice()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var first = await SeedLoginAsync(database);
        var second = await LoginAsync(database);
        Assert.NotNull((await TryRefreshAsync(database, first.RefreshToken)).Response);
        Assert.NotNull((await TryRefreshAsync(database, second.RefreshToken)).Response);
        var results = await RaceAsync(
            () => TryRefreshAsync(database, first.RefreshToken),
            () => TryRefreshAsync(database, second.RefreshToken));
        Assert.Equal("REFRESH_TOKEN_REUSE_DETECTED", results.First.Error);
        Assert.Equal("REFRESH_TOKEN_REUSE_DETECTED", results.Second.Error);
        await AssertActiveCountAsync(database, 0);
        await using var context = database.CreateContext();
        Assert.Equal(2, (await context.Users.SingleAsync()).TokenVersion);
    }

    [PostgresFact]
    public async Task Jwt_version_claim_matches_current_user_version_after_password_change()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var oldLogin = await SeedLoginAsync(database);
        await ChangePasswordAsync(database, oldLogin.UserId);
        var newLogin = await LoginAsync(database, NewPassword);
        await using var context = database.CreateContext();
        var user = await context.Users.SingleAsync();
        Assert.Equal(1, user.TokenVersion);
        Assert.Equal("0", ReadVersion(oldLogin.AccessToken));
        Assert.Equal(user.TokenVersion.ToString(), ReadVersion(newLogin.AccessToken));
    }

    [PostgresFact]
    public async Task Concurrent_login_and_password_change_leave_no_active_old_session()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var initialLogin = await SeedLoginAsync(database);

        var results = await RaceAsync(
            async () =>
            {
                try
                {
                    return await LoginAsync(database, Password);
                }
                catch (AppException exception)
                    when (exception.ErrorCode == "INVALID_CREDENTIALS")
                {
                    return null;
                }
            },
            async () =>
            {
                await ChangePasswordAsync(
                    database, initialLogin.UserId);

                return true;
            });

        Assert.True(results.Second);

        await AssertActiveCountAsync(database, 0);

        if (results.First != null)
        {
            var refresh = await TryRefreshAsync(
                database, results.First.RefreshToken);

            Assert.Equal(
                "INVALID_REFRESH_TOKEN", refresh.Error);
        }
    }

    [PostgresFact]
    public async Task Old_password_cannot_create_session_after_password_change()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var initialLogin = await SeedLoginAsync(database);

        await ChangePasswordAsync(
            database, initialLogin.UserId);

        var exception = await Assert.ThrowsAsync<AppException>(
            () => LoginAsync(database, Password));

        Assert.Equal(
            "INVALID_CREDENTIALS", exception.ErrorCode);

        await AssertActiveCountAsync(database, 0);

        var newLogin = await LoginAsync(
            database, NewPassword);

        Assert.NotNull(newLogin);
        Assert.Equal("1", ReadVersion(newLogin.AccessToken));

        await AssertActiveCountAsync(database, 1);
    }

    [PostgresFact]
    public async Task Concurrent_set_password_allows_only_one_success()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var initialLogin = await SeedLoginAsync(database);

        await using (var context = database.CreateContext())
        {
            var user = await context.Users.SingleAsync();

            user.PasswordHash = null;

            await context.SaveChangesAsync();
        }

        async Task<string> TrySetPasswordAsync(string password)
        {
            await using var context = database.CreateContext();

            try
            {
                await CreateService(context).SetPasswordAsync(
                    initialLogin.UserId,
                    new SetPasswordRequest
                    {
                        NewPassword = password
                    },
                    CancellationToken.None);

                return "SUCCESS";
            }
            catch (AppException exception)
            {
                return exception.ErrorCode;
            }
        }

        var results = await RaceAsync(
            () => TrySetPasswordAsync(Password),
            () => TrySetPasswordAsync(NewPassword));

        var outcomes = new[]
        {
        results.First,
        results.Second
    };

        Assert.Single(outcomes, x => x == "SUCCESS");

        Assert.Single(
            outcomes, x => x == "PASSWORD_ALREADY_SET");

        var winningPassword = results.First == "SUCCESS"
            ? Password
            : NewPassword;

        Assert.NotNull(
            await LoginAsync(database, winningPassword));
    }

    private const string GoogleSubject = "google-test-subject";

    private sealed class FakeGoogleValidator : IGoogleTokenValidator
    {
        private readonly Func<CancellationToken, Task<GoogleJsonWebSignature.Payload>> _validate;
        public FakeGoogleValidator(Func<CancellationToken, Task<GoogleJsonWebSignature.Payload>>? validate = null)
        {
            _validate = validate ?? (_ => Task.FromResult(new GoogleJsonWebSignature.Payload
            {
                Subject = GoogleSubject,
                Email = TestEmail,
                EmailVerified = true
            }));
        }
        public Task<GoogleJsonWebSignature.Payload> ValidateAsync(string idToken, CancellationToken cancellationToken)
            => _validate(cancellationToken);
    }

    private static async Task<AuthResponse> GoogleLoginAsync(PostgresTestDatabase database)
    {
        await using var context = database.CreateContext();
        return await CreateService(context, new FakeGoogleValidator()).GoogleLoginAsync(
            new GoogleLoginRequest { IdToken = "test-token" }, CancellationToken.None);
    }

    private static async Task PrepareGoogleUserAsync(PostgresTestDatabase database, bool verified, bool linked)
    {
        await using var context = database.CreateContext();
        var user = await context.Users.SingleAsync();
        user.EmailVerified = verified;
        user.GoogleId = linked ? GoogleSubject : null;
        await context.SaveChangesAsync();
    }

    [PostgresFact]
    public async Task Concurrent_google_login_and_password_change_preserve_session_consistency()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var initial = await SeedLoginAsync(database);
        await PrepareGoogleUserAsync(database, true, true);
        var result = await RaceAsync(() => GoogleLoginAsync(database), async () =>
        {
            await ChangePasswordAsync(database, initial.UserId);
            return true;
        });
        await using var context = database.CreateContext();
        var user = await context.Users.SingleAsync();
        Assert.Equal(1, user.TokenVersion);
        var active = await context.RefreshTokens.CountAsync(x => x.RevokedAtUtc == null);
        // Google login is legitimate even after password change, but an old-version
        // response must not leave an active refresh token.
        Assert.Equal(ReadVersion(result.First.AccessToken) == "1" ? 1 : 0, active);
    }

    [PostgresFact]
    public async Task Concurrent_google_login_requests_cannot_take_over_unverified_account()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var initial = await SeedLoginAsync(database);
        await PrepareGoogleUserAsync(database, false, false);
        var result = await RaceAsync(
            () => TryGoogleRegistrationAsync(database, GoogleSubject, TestEmail),
            () => TryGoogleRegistrationAsync(database, GoogleSubject, TestEmail));
        Assert.Null(result.First.Response);
        Assert.Null(result.Second.Response);
        Assert.Equal("GOOGLE_ACCOUNT_LINK_REQUIRED", result.First.Error);
        Assert.Equal("GOOGLE_ACCOUNT_LINK_REQUIRED", result.Second.Error);
        await using var context = database.CreateContext();
        var user = await context.Users.SingleAsync();
        Assert.Equal(initial.UserId, user.Id);
        Assert.Null(user.GoogleId);
        Assert.False(user.EmailVerified);
        Assert.NotNull(user.PasswordHash);
        Assert.Equal(0, user.TokenVersion);
        await AssertActiveCountAsync(database, 1);
    }

    [PostgresFact]
    public async Task Google_link_rejects_old_password_when_changed_during_validation()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var initial = await SeedLoginAsync(database);
        var entered = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
        var release = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
        using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(30));
        var validator = new FakeGoogleValidator(async ct =>
        {
            entered.TrySetResult(true);
            await release.Task.WaitAsync(ct);
            return new GoogleJsonWebSignature.Payload
            { Subject = GoogleSubject, Email = TestEmail, EmailVerified = true };
        });
        await using var context = database.CreateContext();
        var linking = CreateService(context, validator).LinkGoogleAccountAsync(initial.UserId,
            new LinkGoogleAccountRequest { IdToken = "test-token", CurrentPassword = Password }, timeout.Token);
        try
        {
            await entered.Task.WaitAsync(timeout.Token);
            await ChangePasswordAsync(database, initial.UserId);
        }
        finally { release.TrySetResult(true); }
        var error = await Assert.ThrowsAsync<AppException>(() => linking);
        Assert.Equal("INVALID_CREDENTIALS", error.ErrorCode);
        await using var check = database.CreateContext();
        Assert.Null((await check.Users.SingleAsync()).GoogleId);
    }

    [PostgresFact]
    public async Task Rejected_google_takeover_does_not_allow_unverified_refresh()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var initial = await SeedLoginAsync(database);
        await PrepareGoogleUserAsync(database, false, false);
        var error = await Assert.ThrowsAsync<AppException>(() => GoogleLoginAsync(database));
        Assert.Equal("GOOGLE_ACCOUNT_LINK_REQUIRED", error.ErrorCode);
        await AssertActiveCountAsync(database, 1);
        var refreshed = await TryRefreshAsync(database, initial.RefreshToken);
        Assert.Null(refreshed.Response);
        Assert.Equal(
            "EMAIL_VERIFICATION_REQUIRED",
            refreshed.Error);
        await AssertActiveCountAsync(database, 1);
    }

    [PostgresFact]
    public async Task Concurrent_authorized_google_links_are_idempotent()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var initial = await SeedLoginAsync(database);

        await PrepareGoogleUserAsync(database, true, false);

        async Task<bool> LinkAsync()
        {
            await using var context = database.CreateContext();

            await CreateService(
                context,
                new FakeGoogleValidator())
                .LinkGoogleAccountAsync(
                    initial.UserId,
                    new LinkGoogleAccountRequest
                    {
                        IdToken = "test-token",
                        CurrentPassword = Password
                    },
                    CancellationToken.None);

            return true;
        }

        var result = await RaceAsync(
            () => LinkAsync(),
            () => LinkAsync());

        Assert.True(result.First);
        Assert.True(result.Second);

        await using var context = database.CreateContext();

        var user = await context.Users.SingleAsync();

        Assert.Equal(initial.UserId, user.Id);
        Assert.Equal(0, user.TokenVersion);
        Assert.True(user.EmailVerified);
        Assert.NotNull(user.PasswordHash);
        Assert.Equal(GoogleSubject, user.GoogleId);

        await AssertActiveCountAsync(database, 1);

        var google = await GoogleLoginAsync(database);

        Assert.Equal(initial.UserId, google.UserId);
        Assert.True(google.HasPassword);
        Assert.True(google.EmailVerified);

        Assert.Equal("0", ReadVersion(google.AccessToken));

        Assert.NotNull(
            (await TryRefreshAsync(
                database,
                initial.RefreshToken)).Response);

        Assert.Equal(
            initial.UserId,
            (await LoginAsync(database)).UserId);

        await AssertActiveCountAsync(database, 3);
    }
    [PostgresFact]
    public async Task Google_login_cannot_take_over_verified_unlinked_account()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        await SeedLoginAsync(database);
        var error = await Assert.ThrowsAsync<AppException>(() => GoogleLoginAsync(database));
        Assert.Equal("GOOGLE_ACCOUNT_LINK_REQUIRED", error.ErrorCode);
        await using var context = database.CreateContext();
        var user = await context.Users.SingleAsync();
        Assert.Null(user.GoogleId);
        Assert.NotNull(user.PasswordHash);
        Assert.Equal(0, user.TokenVersion);
        await AssertActiveCountAsync(database, 1);
    }

    private static RegisterRequest CreateRegistrationRequest(
    string username,
    string email)
    {
        return new RegisterRequest
        {
            Username = username,
            FirstName = "Registration",
            LastName = "Test",
            Email = email,
            Password = Password,
            CountryCode = "TR"
        };
    }

    private static async Task<string> TryRegisterAsync(
        PostgresTestDatabase database,
        string username,
        string email,
        params IInterceptor[] interceptors)
    {
        await using var context = database.CreateContext(interceptors);

        try
        {
            var sender = new RecordingEmailSender();

            var service = CreateService(
                context,
                emailSender: sender);

            var registration = await service.RegisterAsync(
                CreateRegistrationRequest(username, email),
                CancellationToken.None);

            await service.VerifyRegistrationAsync(
                new RegistrationVerificationRequest
                {
                    VerificationTicket =
                        registration.VerificationTicket,
                    Code = Assert.IsType<string>(sender.LastCode)
                },
                CancellationToken.None);

            return "SUCCESS";
        }
        catch (AppException exception)
        {
            return exception.ErrorCode;
        }
    }

    [PostgresFact]
    public async Task Concurrent_registration_with_same_email_allows_only_one_user()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var results = await RaceAsync(
            () => TryRegisterAsync(
                database,
                "first-player",
                "same@example.test"),
            () => TryRegisterAsync(
                database,
                "second-player",
                "same@example.test"));

        var outcomes = new[]
        {
            results.First,
            results.Second
        };

        Assert.Single(outcomes, x => x == "SUCCESS");

        Assert.Single(outcomes, x =>
            x == "EMAIL_ALREADY_EXISTS" ||
            x == "REGISTRATION_EMAIL_RATE_LIMIT_EXCEEDED");

        await using var context = database.CreateContext();

        Assert.Equal(1, await context.Users.CountAsync());

        Assert.True(
            (await context.Users.SingleAsync()).EmailVerified);

        Assert.Empty(await context.RefreshTokens.ToListAsync());
    }
    [PostgresFact]
    public async Task Concurrent_registration_with_same_username_allows_only_one_user()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var gate = new UserWriteRaceInterceptor();

        var results = await RaceAsync(
            () => TryRegisterAsync(
                database,
                "same-player",
                "first@example.test",
                gate),
            () => TryRegisterAsync(
                database,
                "same-player",
                "second@example.test",
                gate));

        Assert.Equal(2, gate.ArrivedCount);

        var outcomes = new[]
        {
        results.First,
        results.Second
    };

        Assert.Single(outcomes, x => x == "SUCCESS");

        Assert.Single(
            outcomes,
            x => x == "USERNAME_ALREADY_EXISTS");

        await using var context = database.CreateContext();

        Assert.Equal(1, await context.Users.CountAsync());
    }

    [PostgresFact]
    public async Task Concurrent_registration_with_different_username_casing_allows_only_one_user()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var gate = new UserWriteRaceInterceptor();

        var results = await RaceAsync(
            () => TryRegisterAsync(
                database,
                "ChessPlayer",
                "first@example.test",
                gate),
            () => TryRegisterAsync(
                database,
                "chessplayer",
                "second@example.test",
                gate));

        Assert.Equal(2, gate.ArrivedCount);

        var outcomes = new[]
        {
        results.First,
        results.Second
    };

        Assert.Single(outcomes, x => x == "SUCCESS");

        Assert.Single(
            outcomes,
            x => x == "USERNAME_ALREADY_EXISTS");

        await using var context = database.CreateContext();

        Assert.Equal(1, await context.Users.CountAsync());
    }

    [PostgresFact]
    public async Task Sequential_registration_rejects_username_with_different_casing()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var first = await TryRegisterAsync(
            database,
            "ChessPlayer",
            "first@example.test");

        var second = await TryRegisterAsync(
            database,
            "chessplayer",
            "second@example.test");

        Assert.Equal("SUCCESS", first);

        Assert.Equal(
            "USERNAME_ALREADY_EXISTS",
            second);

        await using var context = database.CreateContext();

        Assert.Equal(1, await context.Users.CountAsync());

        var user = await context.Users.SingleAsync();

        Assert.Equal("ChessPlayer", user.Username);
    }

    [PostgresFact]
    public async Task Concurrent_registration_of_distinct_users_succeeds()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var results = await RaceAsync(
            () => TryRegisterAsync(
                database,
                "first-player",
                "first@example.test"),
            () => TryRegisterAsync(
                database,
                "second-player",
                "second@example.test"));

        Assert.Equal("SUCCESS", results.First);
        Assert.Equal("SUCCESS", results.Second);

        await using var context = database.CreateContext();

        Assert.Equal(2, await context.Users.CountAsync());

        Assert.Equal(
            0,
            await context.RefreshTokens.CountAsync());
    }

    [PostgresFact]
    public async Task Database_rejects_usernames_that_differ_only_by_case()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await using var context = database.CreateContext();

        context.Users.Add(new User
        {
            Username = "ChessPlayer",
            FirstName = "First",
            LastName = "Player",
            Email = "first@example.test",
            CreatedAtUtc = DateTime.UtcNow
        });

        await context.SaveChangesAsync();

        context.Users.Add(new User
        {
            Username = "chessplayer",
            FirstName = "Second",
            LastName = "Player",
            Email = "second@example.test",
            CreatedAtUtc = DateTime.UtcNow
        });

        await Assert.ThrowsAsync<DbUpdateException>(
            () => context.SaveChangesAsync());

        await using var check = database.CreateContext();

        Assert.Equal(1, await check.Users.CountAsync());
    }

    private static FakeGoogleValidator CreateGoogleValidator(
    string subject,
    string email)
    {
        return new FakeGoogleValidator(_ =>
            Task.FromResult(new GoogleJsonWebSignature.Payload
            {
                Subject = subject,
                Email = email,
                EmailVerified = true,
                GivenName = "Google",
                FamilyName = "Player"
            }));
    }

    private static async Task<(AuthResponse? Response, string? Error)>
        TryGoogleRegistrationAsync(
            PostgresTestDatabase database,
            string subject,
            string email,
        params IInterceptor[] interceptors)
    {
        await using var context = database.CreateContext(interceptors);

        var validator = CreateGoogleValidator(subject, email);

        try
        {
            var response = await CreateService(context, validator)
                .GoogleLoginAsync(
                    new GoogleLoginRequest
                    {
                        IdToken = "test-token"
                    },
                    CancellationToken.None);

            return (response, null);
        }
        catch (AppException exception)
        {
            return (null, exception.ErrorCode);
        }
    }

    [PostgresFact]
    public async Task Concurrent_first_google_login_creates_only_one_user()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var gate = new UserWriteRaceInterceptor();

        var results = await RaceAsync(
            () => TryGoogleRegistrationAsync(
                database,
                GoogleSubject,
                TestEmail,
                gate),
            () => TryGoogleRegistrationAsync(
                database,
                GoogleSubject,
                TestEmail,
                gate));

        Assert.Equal(2, gate.ArrivedCount);

        Assert.NotNull(results.First.Response);
        Assert.NotNull(results.Second.Response);

        Assert.Null(results.First.Error);
        Assert.Null(results.Second.Error);

        Assert.Equal(
            results.First.Response!.UserId,
            results.Second.Response!.UserId);

        Assert.NotEqual(
            results.First.Response.RefreshToken,
            results.Second.Response.RefreshToken);

        await using var context = database.CreateContext();

        var user = await context.Users.SingleAsync();

        Assert.Equal(GoogleSubject, user.GoogleId);
        Assert.Equal(TestEmail, user.Email);
        Assert.True(user.EmailVerified);
        Assert.Null(user.PasswordHash);
        Assert.Equal(0, user.TokenVersion);

        var tokens = await context.RefreshTokens
            .AsNoTracking()
            .ToListAsync();

        Assert.Equal(2, tokens.Count);

        Assert.All(tokens, token =>
        {
            Assert.Equal(user.Id, token.UserId);
            Assert.Null(token.RevokedAtUtc);
        });

        Assert.Equal(
            2,
            tokens.Select(x => x.FamilyId).Distinct().Count());
    }

    [PostgresFact]
    public async Task Concurrent_google_registrations_with_same_username_prefix_create_distinct_users()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var gate = new UserWriteRaceInterceptor();

        var results = await RaceAsync(
            () => TryGoogleRegistrationAsync(
                database,
                "google-subject-first",
                "chessplayer@first.test",
                gate),
            () => TryGoogleRegistrationAsync(
                database,
                "google-subject-second",
                "chessplayer@second.test",
                gate));

        Assert.Equal(2, gate.ArrivedCount);

        Assert.NotNull(results.First.Response);
        Assert.NotNull(results.Second.Response);

        Assert.NotEqual(
            results.First.Response!.UserId,
            results.Second.Response!.UserId);

        await using var context = database.CreateContext();

        var users = await context.Users
            .AsNoTracking()
            .ToListAsync();

        Assert.Equal(2, users.Count);

        Assert.Equal(
            2,
            users.Select(x => x.NormalizedUsername)
                .Distinct()
                .Count());

        Assert.Contains(users, x =>
            x.GoogleId == "google-subject-first" &&
            x.Email == "chessplayer@first.test");

        Assert.Contains(users, x =>
            x.GoogleId == "google-subject-second" &&
            x.Email == "chessplayer@second.test");

        Assert.All(users, user =>
        {
            Assert.True(user.EmailVerified);
            Assert.Null(user.PasswordHash);
        });

        Assert.Equal(
            2,
            await context.RefreshTokens.CountAsync(
                x => x.RevokedAtUtc == null));
    }

    [PostgresFact]
    public async Task Concurrent_password_registration_and_google_registration_preserve_single_account()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var gate = new UserWriteRaceInterceptor();

        var results = await RaceAsync(
            () => TryRegisterAsync(
                database,
                "password-player",
                TestEmail,
                gate),
            () => TryGoogleRegistrationAsync(
                database,
                GoogleSubject,
                TestEmail,
                gate));

        Assert.Equal(2, gate.ArrivedCount);

        await using var context = database.CreateContext();
        var user = await context.Users.SingleAsync();
        Assert.Equal(TestEmail, user.Email);
        Assert.Equal(0, user.TokenVersion);
        Assert.Null(user.EmailVerificationCodeHash);
        Assert.Null(user.EmailVerificationCodeExpiresAtUtc);

        if (results.First == "SUCCESS")
        {
            Assert.Null(results.Second.Response);
            Assert.Equal("GOOGLE_ACCOUNT_LINK_REQUIRED", results.Second.Error);
            Assert.Null(user.GoogleId);
            Assert.True(user.EmailVerified);
            Assert.NotNull(user.PasswordHash);
            Assert.Empty(await context.RefreshTokens.ToListAsync());
            Assert.Equal(user.Id, (await LoginAsync(database)).UserId);
        }
        else
        {
            Assert.Equal("EMAIL_ALREADY_EXISTS", results.First);
            Assert.NotNull(results.Second.Response);
            Assert.Null(results.Second.Error);
            Assert.Equal(user.Id, results.Second.Response!.UserId);
            Assert.Equal(GoogleSubject, user.GoogleId);
            Assert.True(user.EmailVerified);
            Assert.Null(user.PasswordHash);
            Assert.Equal("0", ReadVersion(results.Second.Response.AccessToken));
            var token = await context.RefreshTokens.SingleAsync();
            Assert.Equal(user.Id, token.UserId);
            Assert.Null(token.RevokedAtUtc);
        }
    }

    [PostgresFact]
    public async Task Concurrent_different_google_subjects_with_same_email_cannot_create_two_accounts()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var gate = new UserWriteRaceInterceptor();

        var results = await RaceAsync(
            () => TryGoogleRegistrationAsync(
                database,
                "google-subject-first",
                TestEmail,
                gate),
            () => TryGoogleRegistrationAsync(
                database,
                "google-subject-second",
                TestEmail,
                gate));

        Assert.Equal(2, gate.ArrivedCount);

        var outcomes = new[]
        {
        results.First,
        results.Second
    };

        Assert.Single(
            outcomes,
            x => x.Response != null);

        Assert.Single(
            outcomes,
            x => x.Error == "GOOGLE_ACCOUNT_LINK_REQUIRED");

        var winner = results.First.Response != null
            ? "google-subject-first"
            : "google-subject-second";

        await using var context = database.CreateContext();

        var user = await context.Users.SingleAsync();

        Assert.Equal(winner, user.GoogleId);
        Assert.Equal(TestEmail, user.Email);
        Assert.True(user.EmailVerified);
        Assert.Null(user.PasswordHash);

        Assert.Equal(
            1,
            await context.RefreshTokens.CountAsync());

        Assert.Equal(
            1,
            await context.RefreshTokens.CountAsync(
                x => x.RevokedAtUtc == null));
    }

    [PostgresFact]
    public async Task Concurrent_google_link_and_new_google_registration_preserve_unique_google_identity()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var initialLogin = await SeedLoginAsync(database);

        var gate = new UserWriteRaceInterceptor(includeGoogleLink: true);

        async Task<string> TryLinkAsync()
        {
            await using var context = database.CreateContext(gate);

            var validator = CreateGoogleValidator(
                GoogleSubject,
                TestEmail);

            try
            {
                await CreateService(context, validator)
                    .LinkGoogleAccountAsync(
                        initialLogin.UserId,
                        new LinkGoogleAccountRequest
                        {
                            IdToken = "test-token",
                            CurrentPassword = Password
                        },
                        CancellationToken.None);

                return "SUCCESS";
            }
            catch (AppException exception)
            {
                return exception.ErrorCode;
            }
        }

        var results = await RaceAsync(
            () => TryLinkAsync(),
            () => TryGoogleRegistrationAsync(
                database,
                GoogleSubject,
                "different@example.test",
                gate));

        Assert.Equal(2, gate.ArrivedCount);


        Assert.True(
            results.First == "SUCCESS" ||
            results.First == "GOOGLE_ACCOUNT_ALREADY_LINKED");

        await using var context = database.CreateContext();

        var users = await context.Users
            .AsNoTracking()
            .ToListAsync();

        var owner = Assert.Single(
            users,
            x => x.GoogleId == GoogleSubject);

        var originalUser = Assert.Single(
            users,
            x => x.Id == initialLogin.UserId);

        Assert.NotNull(originalUser.PasswordHash);
        Assert.True(originalUser.EmailVerified);

        if (results.First == "SUCCESS")
        {
            Assert.Equal(initialLogin.UserId, owner.Id);
            Assert.Equal(TestEmail, owner.Email);
            Assert.Single(users);

            Assert.Null(results.Second.Response);

            Assert.Equal(
                "GOOGLE_EMAIL_MISMATCH",
                results.Second.Error);

            Assert.Equal(
                1,
                await context.RefreshTokens.CountAsync(
                    x => x.RevokedAtUtc == null));
        }
        else
        {
            Assert.Null(originalUser.GoogleId);
            Assert.Equal(2, users.Count);

            Assert.Equal(
                "different@example.test",
                owner.Email);

            Assert.NotNull(results.Second.Response);

            Assert.Equal(
                owner.Id,
                results.Second.Response!.UserId);

            Assert.Equal(
                2,
                await context.RefreshTokens.CountAsync(
                    x => x.RevokedAtUtc == null));
        }

    }


    [PostgresFact]
    public async Task Registration_trims_username_and_rejects_duplicate()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        Assert.Equal("SUCCESS", await TryRegisterAsync(
            database, "  Oyuncu  ", "first@example.test"));
        Assert.Equal("USERNAME_ALREADY_EXISTS", await TryRegisterAsync(
            database, "Oyuncu", "second@example.test"));
        await using var context = database.CreateContext();
        Assert.Equal("Oyuncu", (await context.Users.SingleAsync()).Username);
    }

    [PostgresFact]
    public async Task Registration_validates_username_length_after_trim()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        foreach (var invalid in new[] { "", "   ", " ab ", new string('a', 51) })
        {
            Assert.Equal("INVALID_USERNAME", await TryRegisterAsync(
                database, invalid, "invalid@example.test"));
        }

        Assert.Equal("SUCCESS", await TryRegisterAsync(
            database, " abc ", "short@example.test"));
        Assert.Equal("SUCCESS", await TryRegisterAsync(
            database, new string('b', 50), "long@example.test"));

        await using var context = database.CreateContext();
        var names = await context.Users.Select(x => x.Username).ToListAsync();
        Assert.Equal(2, names.Count);
        Assert.Contains("abc", names);
        Assert.Contains(new string('b', 50), names);
    }

    [PostgresFact]
    public async Task Registration_username_comparison_matches_postgres_in_all_tested_cultures()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var previousCulture = CultureInfo.CurrentCulture;
        var previousUiCulture = CultureInfo.CurrentUICulture;

        try
        {
            int index = 0;
            foreach (var culture in new[] { "tr-TR", "en-US" })
            {
                CultureInfo.CurrentCulture = CultureInfo.GetCultureInfo(culture);
                CultureInfo.CurrentUICulture = CultureInfo.CurrentCulture;

                foreach (var pair in new[]
                {
                    ("I", "i"), ("I", "ı"), ("İ", "i"), ("İ", "ı"),
                    ("ÇĞÖŞÜ", "çğöşü"), ("É", "é"),
                    ("Σ", "σ"), ("Σ", "ς"), ("é", "e\u0301")
                })
                {
                    var prefix = $"case{index++}_";
                    var first = prefix + pair.Item1;
                    var second = prefix + pair.Item2;

                    await using var context = database.CreateContext();
                    var equal = await context.Database.SqlQuery<bool>(
                        $"SELECT lower({first}) = lower({second}) AS \"Value\"")
                        .SingleAsync();

                    Assert.Equal("SUCCESS", await TryRegisterAsync(
                        database, first, $"{prefix}first@example.test"));

                    var actual = await TryRegisterAsync(
                        database, second, $"{prefix}second@example.test");

                    Assert.True(
                        actual == (equal ? "USERNAME_ALREADY_EXISTS" : "SUCCESS"),
                        $"Culture={culture}; pair={first}/{second}; PostgreSQL equal={equal}; actual={actual}");
                }
            }
        }
        finally
        {
            CultureInfo.CurrentCulture = previousCulture;
            CultureInfo.CurrentUICulture = previousUiCulture;
        }
    }

    [PostgresFact]
    public async Task Google_username_generation_matches_postgres_under_turkish_culture()
    {
        await using var database = await PostgresTestDatabase.CreateAsync();
        var previousCulture = CultureInfo.CurrentCulture;
        try
        {
            CultureInfo.CurrentCulture = CultureInfo.GetCultureInfo("tr-TR");

            // The Google generator starts with the lowercase email prefix.
            // Determine whether the existing spelling collides in this database.
            Assert.Equal("SUCCESS", await TryRegisterAsync(
                database, "chessI", "first@example.test"));

            await using var context = database.CreateContext();
            var equal = await context.Database.SqlQuery<bool>(
                $"SELECT lower({"chessI"}) = lower({"chessi"}) AS \"Value\"")
                .SingleAsync();

            var result = await TryGoogleRegistrationAsync(
                database, "google-culture-subject", "chessi@example.test");

            Assert.Null(result.Error);
            Assert.NotNull(result.Response);
            Assert.Equal(equal ? "chessi1" : "chessi", result.Response!.Username);
        }
        finally
        {
            CultureInfo.CurrentCulture = previousCulture;
        }
    }

    [PostgresFact]
    public async Task Registration_ignores_supplied_country_code()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var result = await TryRegisterAsync(
            database,
            "country-registration",
            "country@example.test");

        Assert.Equal("SUCCESS", result);

        await using var context = database.CreateContext();

        var user = await context.Users
            .AsNoTracking()
            .SingleAsync();

        Assert.Null(user.CountryCode);
        Assert.Null(user.CountryChangedAtUtc);
    }

    [PostgresFact]
    public async Task New_google_user_has_no_country()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var login = await GoogleLoginAsync(database);

        Assert.Null(login.CountryCode);

        await using var context = database.CreateContext();

        var user = await context.Users
            .AsNoTracking()
            .SingleAsync();

        Assert.Equal(login.UserId, user.Id);
        Assert.Equal(GoogleSubject, user.GoogleId);
        Assert.Null(user.CountryCode);
        Assert.Null(user.CountryChangedAtUtc);
    }

    [PostgresFact]
    public async Task Password_login_preserves_existing_country()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var initialLogin = await SeedLoginAsync(database);

        var changedAt = DateTime.UtcNow.Date.AddDays(-2);

        await using (var context = database.CreateContext())
        {
            var user = await context.Users.SingleAsync();

            user.CountryCode = "TR";
            user.CountryChangedAtUtc = changedAt;

            await context.SaveChangesAsync();
        }

        var login = await LoginAsync(database);

        Assert.Equal(initialLogin.UserId, login.UserId);
        Assert.Equal("TR", login.CountryCode);

        await using var check = database.CreateContext();

        var savedUser = await check.Users
            .AsNoTracking()
            .SingleAsync();

        Assert.Equal("TR", savedUser.CountryCode);
        Assert.Equal(changedAt, savedUser.CountryChangedAtUtc);
    }

    [PostgresFact]
    public async Task Google_login_preserves_existing_country()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var initialLogin = await GoogleLoginAsync(database);

        var changedAt = DateTime.UtcNow.Date.AddDays(-2);

        await using (var context = database.CreateContext())
        {
            var user = await context.Users.SingleAsync();

            user.CountryCode = "DE";
            user.CountryChangedAtUtc = changedAt;

            await context.SaveChangesAsync();
        }

        var login = await GoogleLoginAsync(database);

        Assert.Equal(initialLogin.UserId, login.UserId);
        Assert.Equal("DE", login.CountryCode);

        await using var check = database.CreateContext();

        var savedUser = await check.Users
            .AsNoTracking()
            .SingleAsync();

        Assert.Equal("DE", savedUser.CountryCode);
        Assert.Equal(changedAt, savedUser.CountryChangedAtUtc);
    }

    [PostgresFact]
    public async Task Password_reset_consumes_the_code_and_revokes_prior_sessions()
    {
        await using var db = await PostgresTestDatabase.CreateAsync();
        var login = await SeedLoginAsync(db);
        await using var context = db.CreateContext();
        var sender = new RecordingEmailSender();
        var service = CreateService(context, emailSender: sender);
        await service.RequestPasswordResetAsync(new PasswordResetCodeRequest { Email = TestEmail }, default);
        var request = new ResetPasswordRequest { Email = TestEmail, Code = Assert.IsType<string>(sender.LastCode), NewPassword = NewPassword };
        await service.ResetPasswordAsync(request, default);
        var repeat = await Assert.ThrowsAsync<AppException>(() => service.ResetPasswordAsync(request, default));
        Assert.Equal("PASSWORD_RESET_CODE_INVALID", repeat.ErrorCode);
        await AssertActiveCountAsync(db, 0);
        var current = await LoginAsync(db, NewPassword);
        Assert.NotEqual(ReadVersion(login.AccessToken), ReadVersion(current.AccessToken));
        var saved = await context.Users.AsNoTracking().SingleAsync();
        Assert.Null(saved.PasswordResetCodeHash);
        Assert.True(saved.EmailVerified);
    }

    [PostgresFact]
    public async Task Fifth_incorrect_reset_code_invalidates_the_challenge_without_changing_password()
    {
        await using var db = await PostgresTestDatabase.CreateAsync();
        await SeedLoginAsync(db);
        await using var context = db.CreateContext();
        var sender = new RecordingEmailSender();
        var service = CreateService(context, emailSender: sender);
        await service.RequestPasswordResetAsync(new PasswordResetCodeRequest { Email = TestEmail }, default);
        var code = Assert.IsType<string>(sender.LastCode);
        var request = new ResetPasswordRequest { Email = TestEmail, Code = code == "000000" ? "000001" : "000000", NewPassword = NewPassword };
        for (int i = 0; i < 5; i++)
        {
            var failure = await Assert.ThrowsAsync<AppException>(() => service.ResetPasswordAsync(request, default));
            Assert.Equal("PASSWORD_RESET_CODE_INVALID", failure.ErrorCode);
        }
        request.Code = code;
        var denied = await Assert.ThrowsAsync<AppException>(() => service.ResetPasswordAsync(request, default));
        Assert.Equal("PASSWORD_RESET_CODE_INVALID", denied.ErrorCode);
        var user = await context.Users.AsNoTracking().SingleAsync();
        Assert.Equal(5, user.PasswordResetFailedAttempts);
        Assert.Null(user.PasswordResetCodeHash);
        await AssertActiveCountAsync(db, 1);
        Assert.Equal(user.Id, (await LoginAsync(db)).UserId);
    }



    [PostgresFact]
    public async Task Password_login_reports_no_google_account()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var login = await SeedLoginAsync(database);

        Assert.False(login.HasGoogleAccount);
        Assert.True(login.HasPassword);
    }

    [PostgresFact]
    public async Task Password_login_reports_existing_google_link()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await SeedLoginAsync(database);
        await PrepareGoogleUserAsync(database, true, true);

        var login = await LoginAsync(database);

        Assert.True(login.HasGoogleAccount);
        Assert.True(login.HasPassword);
    }

    [PostgresFact]
    public async Task Google_login_reports_existing_google_link()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var initial = await SeedLoginAsync(database);
        await PrepareGoogleUserAsync(database, true, true);

        var login = await GoogleLoginAsync(database);

        Assert.Equal(initial.UserId, login.UserId);
        Assert.True(login.HasGoogleAccount);
        Assert.True(login.HasPassword);
    }

    [PostgresFact]
    public async Task Refresh_reports_no_google_account()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var login = await SeedLoginAsync(database);

        var result = await TryRefreshAsync(
            database,
            login.RefreshToken);

        Assert.NotNull(result.Response);
        Assert.False(result.Response!.HasGoogleAccount);
    }

    [PostgresFact]
    public async Task Refresh_reports_google_link_added_after_login()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var initial = await SeedLoginAsync(database);

        Assert.False(initial.HasGoogleAccount);

        await using (var context = database.CreateContext())
        {
            await CreateService(
                context,
                new FakeGoogleValidator())
                .LinkGoogleAccountAsync(
                    initial.UserId,
                    new LinkGoogleAccountRequest
                    {
                        IdToken = "test-token",
                        CurrentPassword = Password
                    },
                    CancellationToken.None);
        }

        var result = await TryRefreshAsync(
            database,
            initial.RefreshToken);

        Assert.NotNull(result.Response);
        Assert.True(result.Response!.HasGoogleAccount);
        Assert.True(result.Response.HasPassword);
        Assert.True(result.Response.EmailVerified);
    }

    [PostgresFact]
    public async Task New_google_registration_reports_google_account()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var login = await GoogleLoginAsync(database);

        Assert.True(login.HasGoogleAccount);
        Assert.False(login.HasPassword);
        Assert.True(login.EmailVerified);

        var refreshed = await TryRefreshAsync(
            database,
            login.RefreshToken);

        Assert.NotNull(refreshed.Response);
        Assert.True(refreshed.Response!.HasGoogleAccount);
        Assert.False(refreshed.Response.HasPassword);
    }

    [PostgresFact]
    public async Task Registration_wrong_code_does_not_create_account()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        await using var context = database.CreateContext();

        var sender = new RecordingEmailSender();
        var service = CreateService(context, emailSender: sender);

        var registration = await service.RegisterAsync(
            CreateRegistrationRequest("otp-player", TestEmail),
            default);

        var code = Assert.IsType<string>(sender.LastCode);

        await Assert.ThrowsAsync<AppException>(
            () => service.VerifyRegistrationAsync(
                new RegistrationVerificationRequest
                {
                    VerificationTicket =
                        registration.VerificationTicket,
                    Code = code == "000000" ? "000001" : "000000"
                },
                default));

        context.ChangeTracker.Clear();

        Assert.Empty(await context.Users.ToListAsync());
        Assert.Empty(await context.RefreshTokens.ToListAsync());

        var pending = await context.PendingRegistrations
            .SingleAsync();

        Assert.Equal(1, pending.FailedAttempts);
    }

    [PostgresFact]
    public async Task Legacy_unverified_account_cannot_login_or_refresh()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var initial = await SeedLoginAsync(database);

        await PrepareGoogleUserAsync(database, false, false);

        var loginError = await Assert.ThrowsAsync<AppException>(
            () => LoginAsync(database));

        Assert.Equal(
            "EMAIL_VERIFICATION_REQUIRED",
            loginError.ErrorCode);

        var refresh = await TryRefreshAsync(
            database,
            initial.RefreshToken);

        Assert.Null(refresh.Response);

        Assert.Equal(
            "EMAIL_VERIFICATION_REQUIRED",
            refresh.Error);
    }

    [PostgresFact]
    public async Task Legacy_verification_revokes_previous_sessions()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var initial = await SeedLoginAsync(database);

        await PrepareGoogleUserAsync(database, false, false);

        await using var context = database.CreateContext();

        var sender = new RecordingEmailSender();
        var service = CreateService(context, emailSender: sender);

        await service.RequestLegacyVerificationAsync(
            new LegacyVerificationRequest
            {
                Email = TestEmail,
                Password = Password
            },
            default);

        await service.ConfirmLegacyVerificationAsync(
            new LegacyVerificationConfirmRequest
            {
                Email = TestEmail,
                Password = Password,
                Code = Assert.IsType<string>(sender.LastCode)
            },
            default);

        context.ChangeTracker.Clear();

        var user = await context.Users.SingleAsync();

        Assert.True(user.EmailVerified);
        Assert.Equal(1, user.TokenVersion);

        await AssertActiveCountAsync(database, 0);

        var login = await LoginAsync(database);

        Assert.True(login.EmailVerified);
        Assert.Equal("1", ReadVersion(login.AccessToken));
    }

    [PostgresFact]
    public async Task Email_change_requires_verification_and_revokes_sessions()
    {
        await using var database =
            await PostgresTestDatabase.CreateAsync();

        var initial = await SeedLoginAsync(database);

        await using var context = database.CreateContext();

        var sender = new RecordingEmailSender();
        var service = CreateService(context, emailSender: sender);

        const string newEmail = "changed@example.test";

        await service.RequestEmailChangeAsync(
            initial.UserId,
            new ChangeEmailRequest
            {
                NewEmail = newEmail,
                CurrentPassword = Password
            },
            default);

        context.ChangeTracker.Clear();

        var pending = await context.Users.SingleAsync();

        Assert.Equal(TestEmail, pending.Email);
        Assert.Equal(newEmail, pending.PendingEmail);
        Assert.True(pending.EmailVerified);

        await service.ConfirmEmailChangeAsync(
            initial.UserId,
            new ConfirmEmailChangeRequest
            {
                NewEmail = newEmail,
                CurrentPassword = Password,
                Code = Assert.IsType<string>(sender.LastCode)
            },
            default);

        context.ChangeTracker.Clear();

        var changed = await context.Users.SingleAsync();

        Assert.Equal(newEmail, changed.Email);
        Assert.True(changed.EmailVerified);
        Assert.Null(changed.PendingEmail);
        Assert.Null(changed.EmailChangeCodeHash);
        Assert.Equal(1, changed.TokenVersion);

        await AssertActiveCountAsync(database, 0);

        await Assert.ThrowsAsync<AppException>(
            () => LoginAsync(database));

        var login = await service.LoginAsync(
            new LoginRequest
            {
                Email = newEmail,
                Password = Password
            },
            default);

        Assert.Equal(initial.UserId, login.UserId);
        Assert.True(login.EmailVerified);
    }

    private static string ReadVersion(string token) =>
        new JwtSecurityTokenHandler().ReadJwtToken(token).Claims
            .Single(x => x.Type == "token_version").Value;

    private static OtpHashService CreateOtpHashService() =>
        new(Options.Create(new OtpSettings
        {
            Secret = Convert.ToBase64String(
                System.Text.Encoding.UTF8.GetBytes(
                    new string('o', 32)))
        }));

    private static AuthService CreateService(ApplicationDbContext context, IGoogleTokenValidator? googleTokenValidator = null, IEmailSender? emailSender = null) => new(
        context, new PasswordHasher<User>(), Options.Create(new JwtSettings
        {
            Secret = new string('s', 64),
            Issuer = "DailyChessPuzzleApi.Tests",
            Audience = "DailyChessPuzzleClient.Tests",
            ExpirationMinutes = 60
        }), new ConfigurationBuilder().Build(), emailSender ?? new RecordingEmailSender(), CreateOtpHashService(), googleTokenValidator);

    private static async Task<AuthResponse> SeedLoginAsync(PostgresTestDatabase database)
    {
        await using var context = database.CreateContext();
        var user = new User
        {
            Username = "auth-race",
            FirstName = "Auth",
            LastName = "Race",
            Email = TestEmail,
            EmailVerified = true,
            CreatedAtUtc = DateTime.UtcNow
        };
        user.PasswordHash = new PasswordHasher<User>().HashPassword(user, Password);
        context.Users.Add(user);
        await context.SaveChangesAsync();
        return await LoginAsync(database);
    }

    private static async Task<AuthResponse> LoginAsync(PostgresTestDatabase database, string password = Password)
    {
        await using var context = database.CreateContext();
        return await CreateService(context).LoginAsync(new LoginRequest
        { Email = TestEmail, Password = password }, CancellationToken.None);
    }

    private static async Task<(AuthResponse? Response, string? Error)> TryRefreshAsync(
        PostgresTestDatabase database, string token)
    {
        await using var context = database.CreateContext();
        try
        {
            return (await CreateService(context).RefreshAsync(new RefreshTokenRequest
            { RefreshToken = token }, CancellationToken.None), null);
        }
        catch (AppException exception) { return (null, exception.ErrorCode); }
    }

    private static async Task LogoutAsync(PostgresTestDatabase database, string token)
    {
        await using var context = database.CreateContext();
        await CreateService(context).LogoutAsync(new RefreshTokenRequest
        { RefreshToken = token }, CancellationToken.None);
    }

    private static async Task ChangePasswordAsync(PostgresTestDatabase database, int userId)
    {
        await using var context = database.CreateContext();
        await CreateService(context).ChangePasswordAsync(userId, new ChangePasswordRequest
        { CurrentPassword = Password, NewPassword = NewPassword }, CancellationToken.None);
    }

    private static async Task AssertActiveCountAsync(PostgresTestDatabase database, int expected)
    {
        await using var context = database.CreateContext();
        Assert.Equal(expected, await context.RefreshTokens.CountAsync(x => x.RevokedAtUtc == null));
    }

    private static async Task<(TFirst First, TSecond Second)> RaceAsync<TFirst, TSecond>(
        Func<Task<TFirst>> first, Func<Task<TSecond>> second)
    {
        var gate = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
        var a = Task.Run(async () => { await gate.Task; return await first(); });
        var b = Task.Run(async () => { await gate.Task; return await second(); });
        gate.SetResult(true);
        await Task.WhenAll(a, b).WaitAsync(TimeSpan.FromSeconds(60));
        return (await a, await b);
    }

    private sealed class RecordingEmailSender : IEmailSender
    {
        public string? LastCode { get; private set; }

        public string? LastAccountDeletionCode { get; private set; }

        public string? LastAccountDeletionEmail { get; private set; }

        public void EnsureConfigured()
        {
        }

        public Task SendVerificationCodeAsync(
            string email,
            string code,
            CancellationToken cancellationToken)
        {
            LastCode = code;
            return Task.CompletedTask;
        }

        public Task SendPasswordResetCodeAsync(
            string email,
            string code,
            CancellationToken cancellationToken)
        {
            LastCode = code;
            return Task.CompletedTask;
        }

        public Task SendAccountDeletionCodeAsync(
            string email,
            string code,
            CancellationToken cancellationToken)
        {
            cancellationToken.ThrowIfCancellationRequested();

            LastAccountDeletionCode = code;
            LastAccountDeletionEmail = email;

            return Task.CompletedTask;
        }
    }
}
