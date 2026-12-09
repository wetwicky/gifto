using System.Text.Json;

namespace Gifto.Api;

/// <summary>
/// The current privacy policy and terms versions: the same file the site
/// serves (<c>web-static/legal/versions.json</c>, architecture §4.3),
/// embedded at build time so there is one source of truth.
/// </summary>
public sealed record LegalVersions(string TermsVersion, string PrivacyVersion)
{
    private const string ResourceName = "legal-versions.json";
    private const string DraftPrefix = "draft";

    internal static LegalVersions LoadEmbedded()
    {
        using var stream = typeof(LegalVersions).Assembly.GetManifestResourceStream(ResourceName)
            ?? throw new InvalidOperationException($"Embedded resource {ResourceName} is missing.");
        using var document = JsonDocument.Parse(stream);
        var root = document.RootElement;
        if (root.GetProperty("schemaVersion").GetInt32() != 1)
        {
            throw new InvalidOperationException("Unsupported legal versions schemaVersion.");
        }

        return new LegalVersions(
            root.GetProperty("termsVersion").GetString() ?? "",
            root.GetProperty("privacyVersion").GetString() ?? "");
    }

    public bool IsDraft =>
        TermsVersion.StartsWith(DraftPrefix, StringComparison.Ordinal)
        || PrivacyVersion.StartsWith(DraftPrefix, StringComparison.Ordinal);

    public bool Matches(string termsVersion, string privacyVersion) =>
        string.Equals(TermsVersion, termsVersion, StringComparison.Ordinal)
        && string.Equals(PrivacyVersion, privacyVersion, StringComparison.Ordinal);
}

/// <summary>Refuses to start in Production with draft legal versions (architecture §4.3).</summary>
internal sealed class LegalVersionsStartupCheck(LegalVersions versions, IHostEnvironment environment) : IHostedService
{
    public Task StartAsync(CancellationToken cancellationToken)
    {
        if (environment.IsProduction() && versions.IsDraft)
        {
            throw new InvalidOperationException(
                "The legal versions in web-static/legal/versions.json start with 'draft', which is refused in Production.");
        }

        return Task.CompletedTask;
    }

    public Task StopAsync(CancellationToken cancellationToken) => Task.CompletedTask;
}
