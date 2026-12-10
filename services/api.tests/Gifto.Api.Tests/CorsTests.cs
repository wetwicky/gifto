using System.Net;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;

namespace Gifto.Api.Tests;

/// <summary>Architecture §9.1: CORS is limited to the web origin.</summary>
public sealed class CorsTests : IClassFixture<CorsTests.WebOriginFactory>
{
    private const string WebOrigin = "http://localhost:4200";

    private readonly WebOriginFactory _factory;

    public CorsTests(WebOriginFactory factory)
    {
        _factory = factory;
    }

    [Fact]
    public async Task Preflight_FromTheWebOrigin_IsAllowed()
    {
        using var client = _factory.CreateClient();

        var response = await client.SendAsync(Preflight(WebOrigin));

        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
        Assert.Equal([WebOrigin], response.Headers.GetValues("Access-Control-Allow-Origin"));
    }

    [Fact]
    public async Task Preflight_FromAnotherOrigin_IsNotAllowed()
    {
        using var client = _factory.CreateClient();

        var response = await client.SendAsync(Preflight("https://evil.example"));

        Assert.False(response.Headers.Contains("Access-Control-Allow-Origin"));
    }

    private static HttpRequestMessage Preflight(string origin)
    {
        var request = new HttpRequestMessage(HttpMethod.Options, "/v1/onboarding");
        request.Headers.Add("Origin", origin);
        request.Headers.Add("Access-Control-Request-Method", "POST");
        request.Headers.Add("Access-Control-Request-Headers", "authorization,content-type");
        return request;
    }

    public sealed class WebOriginFactory : WebApplicationFactory<Program>
    {
        protected override IHost CreateHost(IHostBuilder builder)
        {
            builder.UseEnvironment("Development");
            builder.ConfigureHostConfiguration(config =>
            {
                config.AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["Cors:WebOrigins:0"] = WebOrigin,
                });
            });

            return base.CreateHost(builder);
        }
    }
}
