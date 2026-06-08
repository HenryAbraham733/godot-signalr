using Microsoft.IdentityModel.Tokens;

namespace AuthServer;

public record JwtSettings(string Issuer, string Audience, SymmetricSecurityKey SigningKey);
