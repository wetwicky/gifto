using Gifto.Domain;

namespace Gifto.Api.Tests;

public sealed class UserIdsTests
{
    [Fact]
    public void ForAuthUid_IsTheLowercaseSha256HexOfTheUtf8Bytes()
    {
        // FIPS 180-2 test vector for "abc".
        Assert.Equal(
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
            UserIds.ForAuthUid("abc"));
    }

    [Fact]
    public void ForAuthUid_HashesNonAsciiAsUtf8()
    {
        // SHA-256 of the bytes 0x C3 A9 ("é" in UTF-8).
        Assert.Equal(
            "4a99557e4033c3539de2eb65472017cad5f9557f7a0625a09f1c3f6e2ba69c4c",
            UserIds.ForAuthUid("é"));
    }

    [Fact]
    public void ForAuthUid_IsStableAndDistinct()
    {
        Assert.Equal(UserIds.ForAuthUid("uid-1"), UserIds.ForAuthUid("uid-1"));
        Assert.NotEqual(UserIds.ForAuthUid("uid-1"), UserIds.ForAuthUid("uid-2"));
        Assert.Matches("^[0-9a-f]{64}$", UserIds.ForAuthUid("uid-1"));
    }

    [Theory]
    [InlineData("")]
    [InlineData("  ")]
    public void ForAuthUid_RefusesABlankUid(string authUid)
    {
        Assert.ThrowsAny<ArgumentException>(() => UserIds.ForAuthUid(authUid));
    }
}
