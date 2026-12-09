namespace Gifto.Infrastructure.Cosmos;

public sealed class CosmosOptions
{
    public const string SectionName = "Cosmos";

    public string Endpoint { get; set; } = "";

    /// <summary>Account key. The local emulator accepts any key.</summary>
    public string Key { get; set; } = "";

    public string Database { get; set; } = "gifto";

    /// <summary>Create the database and containers on first use. Emulator only.</summary>
    public bool CreateIfMissing { get; set; }
}
