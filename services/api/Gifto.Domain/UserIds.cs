using System.Security.Cryptography;
using System.Text;

namespace Gifto.Domain;

/// <summary>
/// The gifto <c>userId</c> is derived from the Firebase uid (ADR 0009), so a
/// second profile for one account hits the same Cosmos (id, partition key) pair
/// and is refused by the database itself.
/// </summary>
public static class UserIds
{
    /// <summary>Lowercase hex SHA-256 of the UTF-8 bytes of the Firebase uid: 64 characters.</summary>
    public static string ForAuthUid(string authUid)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(authUid);
        return Convert.ToHexStringLower(SHA256.HashData(Encoding.UTF8.GetBytes(authUid)));
    }
}
