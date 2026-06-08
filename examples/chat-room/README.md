# Chat Room Example

Broadcast chat with usernames, join/leave notifications, and message history.

**Demonstrates:**
- `hub.send(method, args)` — fire-and-forget for `SendMessage`.
- `await hub.invoke(method, args)` — request/response for `Join` (returns `bool`) and `GetHistory` (returns an array of objects).
- `hub.on(method, callable)` — handlers for server-pushed `ReceiveMessage`, `UserJoined`, `UserLeft`.

## Server

ASP.NET Core 8 SignalR server in [`ChatRoomServer/`](ChatRoomServer/). Single hub at `/chatHub`. In-memory user list, last 50 messages retained.

```bash
cd ChatRoomServer
dotnet run
```

Listens on `http://localhost:5187`. The SignalR hub URL is `ws://localhost:5187/chatHub`.

### Hub methods

| Method | Args | Returns | Description |
|---|---|---|---|
| `Join` | `string username` | `bool` | Reserves a username for this connection. Returns `false` if taken or invalid. |
| `SendMessage` | `string text` | — | Broadcasts the message. Requires `Join` first. |
| `GetHistory` | — | `ChatMessage[]` | Returns the last 50 messages. |

### Server → Client callbacks

| Method | Args |
|---|---|
| `ReceiveMessage` | `string user, string text, long sentAtUnixMs` |
| `UserJoined` | `string user` |
| `UserLeft` | `string user` |

## Client

Open [`godot-example/`](../../godot-example/) in Godot 4.3+ and run the main scene; pick **Chat Room**. Or open [`scenes/chat_room/chat_room.tscn`](../../godot-example/scenes/chat_room/chat_room.tscn) directly.

Source: [`godot-example/scenes/chat_room/chat_room.gd`](../../godot-example/scenes/chat_room/chat_room.gd).

## Try it

1. Start the server.
2. Start two instances of the Godot demo (use *Debug → Run Multiple Instances → 2* in Godot).
3. Join each with a different username.
4. Messages broadcast across both instances; history shows up when a third user joins.
