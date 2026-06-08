using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;
using Microsoft.IdentityModel.Tokens;

namespace AuthServer.Hubs;

public class AuthHub : Hub
{
    private readonly UserStore _users;
    private readonly JwtSettings _jwt;

    public AuthHub(UserStore users, JwtSettings jwt)
    {
        _users = users;
        _jwt = jwt;
    }

    /// <summary>
    /// Registers a new account and returns a JWT on success.
    /// Returns an AuthResult with success=false and an error message on failure.
    /// </summary>
    public AuthResult Register(string username, string password)
    {
        if (!_users.Register(username, password, out var error))
            return AuthResult.Fail(error);

        return AuthResult.Ok(username, IssueToken(username));
    }

    /// <summary>
    /// Verifies credentials and returns a JWT on success.
    /// </summary>
    public AuthResult Login(string username, string password)
    {
        if (!_users.Verify(username, password))
            return AuthResult.Fail("Invalid username or password.");

        return AuthResult.Ok(username, IssueToken(username));
    }

    /// <summary>
    /// Demonstrates an authenticated endpoint. Requires a valid JWT
    /// (sent via the access_token query string). Returns the caller's name.
    /// </summary>
    [Authorize]
    public string WhoAmI()
    {
        return Context.User?.Identity?.Name ?? "(unknown)";
    }

    public override Task OnConnectedAsync()
    {
        var name = Context.User?.Identity?.Name;
        if (!string.IsNullOrEmpty(name))
            Clients.Caller.SendAsync("AuthenticatedAs", name);
        return base.OnConnectedAsync();
    }

    private string IssueToken(string username)
    {
        var claims = new[]
        {
            new Claim(JwtRegisteredClaimNames.Sub, username),
            new Claim(ClaimTypes.Name, username),
        };
        var creds = new SigningCredentials(_jwt.SigningKey, SecurityAlgorithms.HmacSha256);
        var token = new JwtSecurityToken(
            issuer: _jwt.Issuer,
            audience: _jwt.Audience,
            claims: claims,
            expires: DateTime.UtcNow.AddHours(2),
            signingCredentials: creds);
        return new JwtSecurityTokenHandler().WriteToken(token);
    }
}

public class AuthResult
{
    public bool Success { get; set; }
    public string? Username { get; set; }
    public string? Token { get; set; }
    public string? Error { get; set; }

    public static AuthResult Ok(string username, string token) =>
        new() { Success = true, Username = username, Token = token };
    public static AuthResult Fail(string error) =>
        new() { Success = false, Error = error };
}
