namespace Gifto.Infrastructure.Cosmos;

/// <summary>
/// A document of the <c>users</c> container (architecture §8). Never holds a
/// birth date, month or year: only when the 14+ attestation was made.
/// </summary>
public sealed record UserDocument(
    string Id,
    string AuthUid,
    string? Email,
    string? DisplayName,
    DateTimeOffset AgeAttestedAt,
    string TermsVersion,
    string PrivacyVersion,
    DateTimeOffset CreatedAt,
    string Status,
    string? DefaultCurrency = null);
