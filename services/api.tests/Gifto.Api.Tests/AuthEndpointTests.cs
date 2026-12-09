using System.Net;
using System.Net.Http.Headers;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;

namespace Gifto.Api.Tests;

public sealed class AuthEndpointTests
{
    private const string DemoProjectId = "demo-gifto";
    private const string DemoIssuer = "https://securetoken.google.com/demo-gifto";
    private const string NonDemoProjectId = "prod-gifto";

    [Fact]
    public async Task ProtectedEndpoint_WithoutToken_Returns401()
    {
        await using var factory = CreateFactory();
        using var client = factory.CreateClient();

        var response = await client.GetAsync("/__test/protected");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task Emulator_UnsignedToken_WithValidClaims_Returns200()
    {
        await using var factory = CreateFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = Bearer(DemoIssuer, DemoProjectId, DateTimeOffset.UtcNow.AddMinutes(10));

        var response = await client.GetAsync("/__test/protected");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Fact]
    public async Task Emulator_WrongAudience_Returns401()
    {
        await using var factory = CreateFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = Bearer(DemoIssuer, "other-project", DateTimeOffset.UtcNow.AddMinutes(10));

        var response = await client.GetAsync("/__test/protected");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task Emulator_ExpiredToken_Returns401()
    {
        await using var factory = CreateFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = Bearer(DemoIssuer, DemoProjectId, DateTimeOffset.UtcNow.AddHours(-1));

        var response = await client.GetAsync("/__test/protected");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public void EmulatorHost_OutsideDevelopment_FailsStartup()
    {
        using var factory = CreateFactory(environment: "Production", emulatorHost: "127.0.0.1:9099");

        var exception = Assert.ThrowsAny<Exception>(() => factory.CreateClient());

        Assert.Contains("FIREBASE_AUTH_EMULATOR_HOST", exception.ToString(), StringComparison.Ordinal);
    }

    [Fact]
    public async Task Production_UnsignedToken_Returns401()
    {
        await using var factory = CreateFactory(
            environment: "Production",
            emulatorHost: "",
            stubOidc: true);
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = Bearer(DemoIssuer, DemoProjectId, DateTimeOffset.UtcNow.AddMinutes(10));

        var response = await client.GetAsync("/__test/protected");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task Emulator_TokenForNonDemoProjectId_Returns401()
    {
        await using var factory = CreateFactory();
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = Bearer(
            $"https://securetoken.google.com/{NonDemoProjectId}",
            NonDemoProjectId,
            DateTimeOffset.UtcNow.AddMinutes(10));

        var response = await client.GetAsync("/__test/protected");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task EmulatorHost_NonDemoConfiguredProject_RejectsUnsignedToken()
    {
        await using var factory = CreateFactory(projectId: NonDemoProjectId, stubOidc: true);
        using var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = Bearer(
            $"https://securetoken.google.com/{NonDemoProjectId}",
            NonDemoProjectId,
            DateTimeOffset.UtcNow.AddMinutes(10));

        var response = await client.GetAsync("/__test/protected");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    private static AuthenticationHeaderValue Bearer(string issuer, string audience, DateTimeOffset expires)
    {
        return new AuthenticationHeaderValue("Bearer", UnsignedTokens.Create(issuer, audience, expires));
    }

    private static WebApplicationFactory<Program> CreateFactory(
        string environment = "Development",
        string projectId = DemoProjectId,
        string emulatorHost = "127.0.0.1:9099",
        bool stubOidc = false)
    {
        return new ConfiguredApiFactory(environment, projectId, emulatorHost, stubOidc);
    }

    private sealed class ConfiguredApiFactory : WebApplicationFactory<Program>
    {
        private readonly string _environment;
        private readonly string _projectId;
        private readonly string _emulatorHost;
        private readonly bool _stubOidc;

        public ConfiguredApiFactory(string environment, string projectId, string emulatorHost, bool stubOidc)
        {
            _environment = environment;
            _projectId = projectId;
            _emulatorHost = emulatorHost;
            _stubOidc = stubOidc;
        }

        protected override IHost CreateHost(IHostBuilder builder)
        {
            // WebApplicationFactory's deferred host only honors environment and
            // configuration that are present before the entry point runs.
            builder.UseEnvironment(_environment);
            builder.ConfigureHostConfiguration(config =>
            {
                config.AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["Auth:Issuer"] = $"https://securetoken.google.com/{_projectId}",
                    ["Auth:Audience"] = _projectId,
                    ["Auth:ProjectId"] = _projectId,
                    ["FIREBASE_AUTH_EMULATOR_HOST"] = _emulatorHost,
                });
            });

            return base.CreateHost(builder);
        }

        protected override void ConfigureWebHost(IWebHostBuilder builder)
        {
            builder.ConfigureServices(services =>
            {
                services.AddSingleton<IStartupFilter, ProtectedEndpointStartupFilter>();
                services.AddSingleton(new LegalVersions("2026-12-01", "2026-12-01"));
                if (_stubOidc)
                {
                    var issuer = $"https://securetoken.google.com/{_projectId}";
                    services.PostConfigure<JwtBearerOptions>(JwtBearerDefaults.AuthenticationScheme, options =>
                    {
                        options.BackchannelHttpHandler = new StubOidcHandler(issuer);
                    });
                }
            });
        }
    }
}
