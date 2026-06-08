# GDSignalR

**ASP.NET Core SignalR client for Godot 4.3+** — pure GDScript, no native bindings.

| | |
|---|---|
| **Plugin** | [`addons/GDSignalR/`](addons/GDSignalR/) — copy this folder into your project to use the addon. |
| **Demo project** | [`godot-example/`](godot-example/) — open in Godot 4.3+. Run `scenes/main_menu.tscn` to pick a demo. |
| **Server examples (.NET 8)** | [`examples/`](examples/) — one ASP.NET Core SignalR project per demo. |

## Repo layout

```
godot-SignalR/
├── README.md                              ← you are here
├── godot-example/                         ← Godot 4.3+ demo project
│   ├── project.godot
│   ├── scenes/                            ← demo scenes
│   │   ├── main_menu.tscn / .gd
│   │   ├── chat_room/
│   │   ├── guess_word/
│   │   └── login_register/
│   └── addons/
│       └── GDSignalR/                     ← THE PLUGIN — what you ship
│           ├── plugin.cfg
│           ├── plugin.gd
│           ├── HubConnection.gd
│           ├── SignalRClient.gd
│           ├── WebSocketTransport.gd
│           ├── HandshakeProtocol.gd
│           ├── MessageParser.gd
│           ├── README.md                  ← plugin docs (also rendered on AssetLib)
│           └── LICENSE
└── examples/                              ← .NET 8 server projects
    ├── chat-room/
    │   ├── README.md
    │   └── ChatRoomServer/                ← `dotnet run` from here
    ├── guess-word/
    │   ├── README.md
    │   └── GuessWordServer/
    └── login-register/
        ├── README.md
        └── AuthServer/
```

## Trying the demos

Each demo needs its server running on a specific port (so they don't clash):

| Demo | Server port | Run server | Run client |
|---|---|---|---|
| Chat room | `5187` | `cd examples/chat-room/ChatRoomServer && dotnet run` | Godot → main menu → *Chat Room* |
| Guess the word | `5188` | `cd examples/guess-word/GuessWordServer && dotnet run` | Godot → main menu → *Guess the Word* |
| Login / Register | `5189` | `cd examples/login-register/AuthServer && dotnet run` | Godot → main menu → *Login / Register* |

Open the Godot project at [`godot-example/`](godot-example/), then run the main scene.

## Using the plugin in your own project

1. Copy [`godot-example/addons/GDSignalR/`](godot-example/addons/GDSignalR/) into your project's `addons/` folder.
2. Enable **GDSignalR** in *Project Settings → Plugins*.
3. Use it:

```gdscript
var hub := HubConnection.new()
add_child(hub)
hub.on("ReceiveMessage", func(user, text): print(user, ": ", text))
hub.connect_to_url("ws://localhost:5000/chatHub")
await hub.connected
hub.send("SendMessage", ["Godot", "Hello!"])
var result = await hub.invoke("GetData", [])
```

Full API reference: [`addons/GDSignalR/README.md`](addons/GDSignalR/README.md).

## Publishing to the Godot Asset Library

The asset library only needs the contents of `addons/GDSignalR/`. When submitting:

- **Repository version** → tag (`v1.0.0`)
- The asset library will fetch the repo and use the `addons/` subtree.

## Author & Support


- 💬 **Bugs / questions** → [open an issue]
- 💌 **Contact me in discord** → immortalcoder0x
- 🌐 **Website** → <https://chainlabsdev.com/>


## License

MIT — see [LICENSE](addons/GDSignalR/LICENSE).
