using System.Security.Cryptography;

namespace Gifto.Api;

/// <summary>ULID (https://github.com/ulid/spec): 48-bit milliseconds, 80 random bits, Crockford base32.</summary>
internal static class Ulid
{
    private const string Alphabet = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";

    public static string New(DateTimeOffset now)
    {
        Span<byte> bytes = stackalloc byte[16];
        var milliseconds = now.ToUnixTimeMilliseconds();
        for (var i = 5; i >= 0; i--)
        {
            bytes[i] = (byte)(milliseconds & 0xFF);
            milliseconds >>= 8;
        }

        RandomNumberGenerator.Fill(bytes[6..]);

        var value = new UInt128(
            BitConverter.ToUInt64([.. bytes[..8].ToArray().Reverse()]),
            BitConverter.ToUInt64([.. bytes[8..].ToArray().Reverse()]));
        Span<char> chars = stackalloc char[26];
        for (var i = 25; i >= 0; i--)
        {
            chars[i] = Alphabet[(int)(value & 31)];
            value >>= 5;
        }

        return new string(chars);
    }
}
