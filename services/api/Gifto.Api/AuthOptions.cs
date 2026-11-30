namespace Gifto.Api;

public sealed class AuthOptions
{
    public const string SectionName = "Auth";

    public string Issuer { get; set; } = "";

    public string Audience { get; set; } = "";

    public string ProjectId { get; set; } = "";
}
