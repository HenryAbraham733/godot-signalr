using System.Collections.Concurrent;
using System.Security.Cryptography;
using System.Text;

namespace AuthServer;

/// <summary>
/// Demo-only in-memory user store. Uses PBKDF2 for password hashing so the
/// example shows the right pattern, but persistence and account recovery
/// are out of scope.
/// </summary>
public class UserStore
{
    private record StoredUser(string Username, byte[] Salt, byte[] Hash);

    private readonly ConcurrentDictionary<string, StoredUser> _users = new(StringComparer.OrdinalIgnoreCase);

    public bool Register(string username, string password, out string error)
    {
        error = "";
        if (string.IsNullOrWhiteSpace(username) || username.Length < 3 || username.Length > 24)
        {
            error = "Username must be 3-24 characters.";
            return false;
        }
        if (string.IsNullOrEmpty(password) || password.Length < 6)
        {
            error = "Password must be at least 6 characters.";
            return false;
        }

        var salt = RandomNumberGenerator.GetBytes(16);
        var hash = Pbkdf2(password, salt);
        var user = new StoredUser(username, salt, hash);

        if (!_users.TryAdd(username, user))
        {
            error = "Username already taken.";
            return false;
        }
        return true;
    }

    public bool Verify(string username, string password)
    {
        if (!_users.TryGetValue(username, out var user)) return false;
        var hash = Pbkdf2(password, user.Salt);
        return CryptographicOperations.FixedTimeEquals(hash, user.Hash);
    }

    private static byte[] Pbkdf2(string password, byte[] salt)
    {
        using var pbkdf2 = new Rfc2898DeriveBytes(
            Encoding.UTF8.GetBytes(password), salt, 100_000, HashAlgorithmName.SHA256);
        return pbkdf2.GetBytes(32);
    }
}
