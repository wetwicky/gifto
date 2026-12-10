using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using Gifto.Infrastructure.Cosmos;
using Microsoft.Azure.Cosmos;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;

namespace Gifto.Api.Tests;

/// <summary>
/// US-GFT-01 and ADR 0005: POST /v1/onboarding, against the Cosmos DB emulator
/// (COSMOS_EMULATOR_ENDPOINT, default http://localhost:8081/).
/// </summary>
public sealed class OnboardingEndpointTests : IClassFixture<OnboardingEndpointTests.EmulatorApiFactory>
{
    private const string ProjectId = "demo-gifto";

    // web-static/legal/versions.json, the single source of the current versions.
    private const string CurrentVersion = "draft-2026-12-09";

    private readonly EmulatorApiFactory _factory;

    public OnboardingEndpointTests(EmulatorApiFactory factory)
    {
        _factory = factory;
    }

    [Fact]
    public async Task VerifiedEmailAccount_WithAttestationAndCurrentVersions_Returns201Profile()
    {
        var authUid = NewAuthUid();
        using var client = ClientFor(authUid, "Marie@Example.com", emailVerified: true);

        var response = await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        using var profile = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        Assert.Matches("^[0-9a-f]{64}$", profile.RootElement.GetProperty("id").GetString());
        Assert.Equal("marie@example.com", profile.RootElement.GetProperty("email").GetString());
    }

    [Fact]
    public async Task SameAccount_OnboardedTwice_Returns409ProfileExists()
    {
        var authUid = NewAuthUid();
        using var client = ClientFor(authUid, "twice@example.com", emailVerified: true);
        var first = await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());

        var second = await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());

        Assert.Equal(HttpStatusCode.Created, first.StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, second.StatusCode);
        Assert.Equal("profile_exists", await ProblemCode(second));
    }

    [Fact]
    public async Task ParallelCallsForTheSameAccount_CreateExactlyOneProfile()
    {
        var authUid = NewAuthUid();
        using var client = ClientFor(authUid, "race@example.com", emailVerified: true);
        using var start = new ManualResetEventSlim(false);

        var calls = Enumerable.Range(0, 8).Select(_ => Task.Run(async () =>
        {
            start.Wait();
            return await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());
        })).ToArray();
        start.Set();
        var responses = await Task.WhenAll(calls);

        Assert.Equal(1, responses.Count(r => r.StatusCode == HttpStatusCode.Created));
        var refused = responses.Where(r => r.StatusCode != HttpStatusCode.Created).ToArray();
        Assert.Equal(7, refused.Length);
        foreach (var response in refused)
        {
            Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
            Assert.Equal("profile_exists", await ProblemCode(response));
        }

        Assert.Single(await StoredProfileIds(authUid));
    }

    [Fact]
    public async Task TheProfileIdIsTheSha256HexOfTheTokenSubject()
    {
        var authUid = NewAuthUid();
        using var client = ClientFor(authUid, "hash@example.com", emailVerified: true);

        var response = await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var expectedId = Convert.ToHexStringLower(SHA256.HashData(Encoding.UTF8.GetBytes(authUid)));
        using var profile = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        Assert.Equal(expectedId, profile.RootElement.GetProperty("id").GetString());
        Assert.Equal([expectedId], await StoredProfileIds(authUid));
        var stored = await ReadProfile(expectedId);
        Assert.Equal(authUid, stored.AuthUid);
    }

    [Fact]
    public async Task UnverifiedEmailAccount_Returns403EmailUnverified_AndCreatesNothing()
    {
        var authUid = NewAuthUid();
        using var unverified = ClientFor(authUid, "later@example.com", emailVerified: false);

        var refused = await unverified.PostAsJsonAsync("/v1/onboarding", ValidRequest());

        Assert.Equal(HttpStatusCode.Forbidden, refused.StatusCode);
        Assert.Equal("email_unverified", await ProblemCode(refused));

        using var verified = ClientFor(authUid, "later@example.com", emailVerified: true);
        var afterVerification = await verified.PostAsJsonAsync("/v1/onboarding", ValidRequest());
        Assert.Equal(HttpStatusCode.Created, afterVerification.StatusCode);
    }

    [Fact]
    public async Task TokenWithoutFirebaseClaim_AndUnverifiedEmail_Returns403_AndCreatesNothing()
    {
        var authUid = NewAuthUid();
        using var client = ClientForToken(Token(authUid, emailVerified: false, signInProvider: null));

        var refused = await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());

        Assert.Equal(HttpStatusCode.Forbidden, refused.StatusCode);
        Assert.Equal("email_unverified", await ProblemCode(refused));
        await AssertNothingWasCreated(authUid);
    }

    [Fact]
    public async Task TokenWithoutFirebaseClaim_EvenWithVerifiedEmail_Returns403_AndCreatesNothing()
    {
        var authUid = NewAuthUid();
        using var client = ClientForToken(Token(authUid, emailVerified: true, signInProvider: null));

        var refused = await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());

        Assert.Equal(HttpStatusCode.Forbidden, refused.StatusCode);
        Assert.Equal("email_unverified", await ProblemCode(refused));
        await AssertNothingWasCreated(authUid);
    }

    [Fact]
    public async Task TokenWithoutEmailVerifiedClaim_Returns403_AndCreatesNothing()
    {
        var authUid = NewAuthUid();
        using var client = ClientForToken(Token(authUid, emailVerified: null, signInProvider: "password"));

        var refused = await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());

        Assert.Equal(HttpStatusCode.Forbidden, refused.StatusCode);
        Assert.Equal("email_unverified", await ProblemCode(refused));
        await AssertNothingWasCreated(authUid);
    }

    [Theory]
    [InlineData("google.com")]
    [InlineData("apple.com")]
    [InlineData("anonymous")]
    [InlineData("custom")]
    public async Task ProviderOutsideTheAllowList_WithUnverifiedEmail_Returns403(string provider)
    {
        var authUid = NewAuthUid();
        using var client = ClientForToken(Token(authUid, emailVerified: false, signInProvider: provider));

        var refused = await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());

        Assert.Equal(HttpStatusCode.Forbidden, refused.StatusCode);
        Assert.Equal("email_unverified", await ProblemCode(refused));
        await AssertNothingWasCreated(authUid);
    }

    [Fact]
    public async Task ProviderOutsideTheAllowList_WithVerifiedEmail_Returns201()
    {
        using var client = ClientForToken(Token(NewAuthUid(), emailVerified: true, signInProvider: "google.com"));

        var response = await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
    }

    [Fact]
    public async Task Facebook_MayLackAVerifiedEmail_ButThenKeepsNoEmail()
    {
        using var client = ClientForToken(Token(NewAuthUid(), emailVerified: false, signInProvider: "facebook.com"));

        var response = await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        using var profile = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        Assert.Equal(JsonValueKind.Null, profile.RootElement.GetProperty("email").ValueKind);
    }

    [Fact]
    public async Task WithoutAgeAttestation_Returns400_AndCreatesNothing()
    {
        var authUid = NewAuthUid();
        using var client = ClientFor(authUid, "no-age@example.com", emailVerified: true);

        var refused = await client.PostAsJsonAsync(
            "/v1/onboarding",
            new { ageAttested14Plus = false, termsVersion = CurrentVersion, privacyVersion = CurrentVersion });

        Assert.Equal(HttpStatusCode.BadRequest, refused.StatusCode);
        Assert.Equal("age_attestation_required", await ProblemCode(refused));

        var withAttestation = await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());
        Assert.Equal(HttpStatusCode.Created, withAttestation.StatusCode);
    }

    [Fact]
    public async Task MissingAgeAttestationField_Returns400_AndCreatesNothing()
    {
        var authUid = NewAuthUid();
        using var client = ClientFor(authUid, "missing@example.com", emailVerified: true);

        var refused = await client.PostAsJsonAsync(
            "/v1/onboarding",
            new { termsVersion = CurrentVersion, privacyVersion = CurrentVersion });

        Assert.Equal(HttpStatusCode.BadRequest, refused.StatusCode);
        Assert.Equal("age_attestation_required", await ProblemCode(refused));
        var afterwards = await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());
        Assert.Equal(HttpStatusCode.Created, afterwards.StatusCode);
    }

    [Fact]
    public async Task AgeAttestationIsCheckedBeforeTheEmailIsVerified()
    {
        using var client = ClientFor(NewAuthUid(), "both@example.com", emailVerified: false);

        var refused = await client.PostAsJsonAsync(
            "/v1/onboarding",
            new { ageAttested14Plus = false, termsVersion = CurrentVersion, privacyVersion = CurrentVersion });

        Assert.Equal(HttpStatusCode.BadRequest, refused.StatusCode);
        Assert.Equal("age_attestation_required", await ProblemCode(refused));
    }

    [Fact]
    public async Task OutdatedLegalVersions_Return409_AndCreateNothing()
    {
        var authUid = NewAuthUid();
        using var client = ClientFor(authUid, "stale@example.com", emailVerified: true);

        var stale = await client.PostAsJsonAsync(
            "/v1/onboarding",
            new { ageAttested14Plus = true, termsVersion = "2020-01-01", privacyVersion = CurrentVersion });
        var stalePrivacy = await client.PostAsJsonAsync(
            "/v1/onboarding",
            new { ageAttested14Plus = true, termsVersion = CurrentVersion, privacyVersion = "2020-01-01" });

        Assert.Equal(HttpStatusCode.Conflict, stale.StatusCode);
        Assert.Equal("legal_version_outdated", await ProblemCode(stale));
        Assert.Equal("legal_version_outdated", await ProblemCode(stalePrivacy));
        var current = await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());
        Assert.Equal(HttpStatusCode.Created, current.StatusCode);
    }

    [Fact]
    public async Task EmailIsCheckedBeforeTheLegalVersions()
    {
        using var client = ClientFor(NewAuthUid(), "order@example.com", emailVerified: false);

        var refused = await client.PostAsJsonAsync(
            "/v1/onboarding",
            new { ageAttested14Plus = true, termsVersion = "2020-01-01", privacyVersion = "2020-01-01" });

        Assert.Equal(HttpStatusCode.Forbidden, refused.StatusCode);
        Assert.Equal("email_unverified", await ProblemCode(refused));
    }

    [Fact]
    public void DraftLegalVersions_RefuseToStartInProduction()
    {
        using var factory = new ProductionFactory();

        var exception = Assert.ThrowsAny<Exception>(() => factory.CreateClient());

        Assert.Contains("draft", exception.ToString(), StringComparison.OrdinalIgnoreCase);
    }

    [Fact]
    public async Task WithoutVersions_Returns400()
    {
        using var client = ClientFor(NewAuthUid(), "no-terms@example.com", emailVerified: true);

        var refused = await client.PostAsJsonAsync(
            "/v1/onboarding",
            new { ageAttested14Plus = true, termsVersion = "", privacyVersion = " " });

        Assert.Equal(HttpStatusCode.BadRequest, refused.StatusCode);
        Assert.Equal("legal_versions_required", await ProblemCode(refused));
    }

    [Fact]
    public async Task WithoutToken_Returns401()
    {
        using var client = _factory.CreateClient();

        var response = await client.PostAsJsonAsync("/v1/onboarding", ValidRequest());

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    private static object ValidRequest() =>
        new { ageAttested14Plus = true, termsVersion = CurrentVersion, privacyVersion = CurrentVersion };

    private static string NewAuthUid() => $"test-{Guid.NewGuid():N}";

    private HttpClient ClientFor(string authUid, string email, bool emailVerified)
    {
        var client = _factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue(
            "Bearer",
            UnsignedTokens.EmailAccount(ProjectId, authUid, email, emailVerified));
        return client;
    }

    private static string Token(string authUid, bool? emailVerified, string? signInProvider) =>
        UnsignedTokens.Account(ProjectId, authUid, "probe@example.com", emailVerified, signInProvider);

    private HttpClient ClientForToken(string token)
    {
        var client = _factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);
        return client;
    }

    /// <summary>A refused call leaves no profile: the same account can still onboard.</summary>
    private async Task AssertNothingWasCreated(string authUid)
    {
        using var verified = ClientFor(authUid, "probe@example.com", emailVerified: true);
        var response = await verified.PostAsJsonAsync("/v1/onboarding", ValidRequest());
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
    }

    private Container UsersContainer()
    {
        var options = _factory.Services.GetRequiredService<IConfiguration>()
            .GetSection(CosmosOptions.SectionName).Get<CosmosOptions>()!;
        var cosmos = new CosmosClient(
            options.Endpoint,
            options.Key,
            new CosmosClientOptions
            {
                ConnectionMode = ConnectionMode.Gateway,
                LimitToEndpoint = true,
                UseSystemTextJsonSerializerWithOptions = new JsonSerializerOptions(JsonSerializerDefaults.Web),
            });
        return cosmos.GetContainer(options.Database, "users");
    }

    /// <summary>The ids of every profile document that holds this Firebase uid.</summary>
    private async Task<IReadOnlyList<string>> StoredProfileIds(string authUid)
    {
        var query = new QueryDefinition("SELECT VALUE c.id FROM c WHERE c.authUid = @authUid")
            .WithParameter("@authUid", authUid);
        using var iterator = UsersContainer().GetItemQueryIterator<string>(query);
        var ids = new List<string>();
        while (iterator.HasMoreResults)
        {
            ids.AddRange(await iterator.ReadNextAsync());
        }

        return ids;
    }

    private async Task<UserDocument> ReadProfile(string id) =>
        (await UsersContainer().ReadItemAsync<UserDocument>(id, new PartitionKey(id))).Resource;

    private static async Task<string?> ProblemCode(HttpResponseMessage response)
    {
        using var problem = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        return problem.RootElement.TryGetProperty("code", out var code) ? code.GetString() : null;
    }

    private sealed class ProductionFactory : WebApplicationFactory<Program>
    {
        protected override IHost CreateHost(IHostBuilder builder)
        {
            builder.UseEnvironment("Production");
            builder.ConfigureHostConfiguration(config =>
            {
                config.AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["Auth:Issuer"] = "https://securetoken.google.com/prod-gifto",
                    ["Auth:Audience"] = "prod-gifto",
                    ["Auth:ProjectId"] = "prod-gifto",
                });
            });

            return base.CreateHost(builder);
        }
    }

    public sealed class EmulatorApiFactory : WebApplicationFactory<Program>
    {
        protected override IHost CreateHost(IHostBuilder builder)
        {
            builder.UseEnvironment("Development");
            builder.ConfigureHostConfiguration(config =>
            {
                config.AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["Auth:Issuer"] = $"https://securetoken.google.com/{ProjectId}",
                    ["Auth:Audience"] = ProjectId,
                    ["Auth:ProjectId"] = ProjectId,
                    ["FIREBASE_AUTH_EMULATOR_HOST"] = "127.0.0.1:9099",
                    ["Cosmos:Endpoint"] = Environment.GetEnvironmentVariable("COSMOS_EMULATOR_ENDPOINT")
                        ?? "http://localhost:8081/",
                });
            });

            return base.CreateHost(builder);
        }
    }
}
