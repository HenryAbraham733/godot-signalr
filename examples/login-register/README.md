# Login / Register Example

End-to-end JWT auth flow. Anonymous client calls `Register` or `Login` → gets a token → reconnects with the token → calls an `[Authorize]`-protected hub method.

**Demonstrates:**
- JWT issuance from a hub method.
- The ASP.NET Core convention for **SignalR + JWT over WebSocket**: token in the `access_token` query string, configured via `JwtBearerOptions.Events.OnMessageReceived`.
- Reconnecting the same `HubConnection` with a token after auth succeeds.
- Calling an `[Authorize]`-protected hub method.

## Server

ASP.NET Core 8 SignalR server in [`AuthServer/`](AuthServer/). Hub at `/authHub`. JWT auth via `Microsoft.AspNetCore.Authentication.JwtBearer`. In-memory user store with PBKDF2 password hashing.

```bash
cd AuthServer
dotnet run
```

Listens on `http://localhost:5189`. Hub URL: `ws://localhost:5189/authHub`.

> ⚠️ **Demo only.** The signing key is hardcoded in `Program.cs` and the user store is in-memory. Replace both before doing anything real.

### Hub methods

| Method | Args | Returns | Auth | Description |
|---|---|---|---|---|
| `Register` | `string username, string password` | `AuthResult` | anonymous | Creates an account and returns a JWT. |
| `Login` | `string username, string password` | `AuthResult` | anonymous | Verifies credentials and returns a JWT. |
| `WhoAmI` | — | `string` | `[Authorize]` | Returns the authenticated username (proves the JWT works). |

`AuthResult` shape:

```json
{ "success": true, "username": "alice", "token": "eyJhbGciOi...", "error": null }
{ "success": false, "username": null, "token": null, "error": "Username already taken." }
```

### Server → Client callbacks

| Method | Args | When |
|---|---|---|
| `AuthenticatedAs` | `string name` | On connect, only if the connection has a valid JWT. |

### How the token reaches the hub

ASP.NET Core's `JwtBearerOptions.Events.OnMessageReceived` reads `?access_token=...` from the WebSocket upgrade request when the path is `/authHub` (see `Program.cs`). The GDSignalR client appends the token to the URL automatically when you pass it as the second argument to `connect_to_url`.

## Client

Source: [`godot-example/scenes/login_register/login_register.gd`](../../godot-example/scenes/login_register/login_register.gd).

Flow:

1. Connect anonymously to `ws://localhost:5189/authHub`.
2. User enters credentials → call `Register` or `Login` → server returns `AuthResult` with a token.
3. Client calls `hub.stop()`, creates a new `HubConnection`, and calls `connect_to_url(URL, token)`.
4. Client calls `WhoAmI` to confirm the token works.

## Try it

1. Start the server.
2. Run the Godot demo, pick **Login / Register**.
3. Type a username + password, press *Register* (or *Login* if you already have one). On success, the *WhoAmI* button becomes available.
4. Press *WhoAmI* — the server replies with your username from the JWT claims.
