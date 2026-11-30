using System.Net;
using System.Text;

namespace Gifto.Api.Tests;

internal sealed class StubOidcHandler : HttpMessageHandler
{
    private readonly string _issuer;

    public StubOidcHandler(string issuer)
    {
        _issuer = issuer;
    }

    protected override Task<HttpResponseMessage> SendAsync(
        HttpRequestMessage request,
        CancellationToken cancellationToken)
    {
        var url = request.RequestUri?.AbsoluteUri ?? "";
        var json = url.Contains("jwks", StringComparison.OrdinalIgnoreCase)
            || url.Contains("certs", StringComparison.OrdinalIgnoreCase)
            ? """{"keys":[]}"""
            : $$"""
            {
              "issuer": "{{_issuer}}",
              "jwks_uri": "https://example.invalid/jwks",
              "authorization_endpoint": "https://example.invalid/auth",
              "token_endpoint": "https://example.invalid/token",
              "response_types_supported": ["id_token"],
              "subject_types_supported": ["public"],
              "id_token_signing_alg_values_supported": ["RS256"]
            }
            """;

        var response = new HttpResponseMessage(HttpStatusCode.OK)
        {
            Content = new StringContent(json, Encoding.UTF8, "application/json"),
        };
        return Task.FromResult(response);
    }
}
