# Guess the Word Example

Hangman-style word guessing. Per-connection game state on the server, immediate feedback to the client.

**Demonstrates:**
- `await hub.invoke(method, args)` returning structured objects — the server returns a `{ status, state }` dictionary on every guess and the client renders it.
- Per-connection state via `ConnectionId` (no auth needed for this demo).

## Server

ASP.NET Core 8 SignalR server in [`GuessWordServer/`](GuessWordServer/). Single hub at `/guessHub`. State stored in a singleton `GameRegistry` keyed by `ConnectionId`.

```bash
cd GuessWordServer
dotnet run
```

Listens on `http://localhost:5188`. Hub URL: `ws://localhost:5188/guessHub`.

### Hub methods

| Method | Args | Returns | Description |
|---|---|---|---|
| `NewGame` | — | `GameState` | Starts a new game, picks a random word, resets state. |
| `Guess` | `string letter` | `GuessResult` | Submits a letter. Returns `{ status, state }` where status is one of `Correct`, `Wrong`, `AlreadyGuessed`, `Won`, `Lost`. |

`GameState` shape (camelCase over the wire):

```json
{
  "mask": "g_d_t",
  "guessed": ["d", "g", "t"],
  "wrongCount": 2,
  "wrongAllowed": 6,
  "finished": false,
  "won": false,
  "reveal": null
}
```

## Client

Source: [`godot-example/scenes/guess_word/guess_word.gd`](../../godot-example/scenes/guess_word/guess_word.gd).

## Try it

1. Start the server.
2. Run the Godot demo, pick **Guess the Word**, press *New Game*, start guessing.
