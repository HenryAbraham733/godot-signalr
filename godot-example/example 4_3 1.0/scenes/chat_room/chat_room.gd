extends Control

## Chat-room demo. Shows the canonical pattern:
##   - on(method, handler)  for server-pushed events
##   - send(method, args)   for fire-and-forget messages
##   - await invoke(...)    for request/response (Join, GetHistory)


const SERVER_URL := "ws://localhost:5187/chatHub"

@onready var username_input: LineEdit = $VBox/JoinRow/UsernameInput
@onready var join_button: Button = $VBox/JoinRow/JoinButton
@onready var status_label: Label = $VBox/StatusLabel
@onready var messages_log: RichTextLabel = $VBox/MessagesLog
@onready var message_input: LineEdit = $VBox/SendRow/MessageInput
@onready var send_button: Button = $VBox/SendRow/SendButton
@onready var back_button: Button = $VBox/BackButton

var hub: HubConnection
var _joined: bool = false


func _ready() -> void:
	hub = HubConnection.new()
	hub.debug_mode(true)
	add_child(hub)

	hub.connected.connect(_on_connected)
	hub.disconnected.connect(_on_disconnected)
	hub.error_occurred.connect(_on_error)

	hub.on("ReceiveMessage", _on_receive_message)
	hub.on("UserJoined", _on_user_joined)
	hub.on("UserLeft", _on_user_left)

	join_button.pressed.connect(_on_join_pressed)
	send_button.pressed.connect(_on_send_pressed)
	message_input.text_submitted.connect(func(_t): _on_send_pressed())
	username_input.text_submitted.connect(func(_t): _on_join_pressed())
	back_button.pressed.connect(_on_back_pressed)

	_set_chat_enabled(false)
	_set_status("Connecting to %s ..." % SERVER_URL)
	hub.connect_to_url(SERVER_URL)


func _on_connected() -> void:
	_set_status("Connected. Enter a username to join.")


func _on_disconnected() -> void:
	_joined = false
	_set_chat_enabled(false)
	_set_status("Disconnected. Will retry...")


func _on_error(msg: String) -> void:
	_append_system("⚠️ " + msg)


func _on_join_pressed() -> void:
	var username := username_input.text.strip_edges()
	if username == "":
		_set_status("Username cannot be empty.")
		return

	join_button.disabled = true
	_set_status("Joining as %s ..." % username)

	var ok: Variant = await hub.invoke("Join", [username])
	if ok != true:
		_set_status("Username taken or invalid. Pick another.")
		join_button.disabled = false
		return

	_joined = true
	_set_chat_enabled(true)
	_set_status("Joined as %s." % username)
	_append_system("You joined as %s" % username)

	# Pull the last 50 messages so newcomers see existing context.
	var history: Variant = await hub.invoke("GetHistory", [])
	if history is Array:
		for entry in history:
			_append_message(entry.get("user", "?"), entry.get("text", ""), entry.get("sentAtUnixMs", 0))


func _on_send_pressed() -> void:
	if not _joined:
		return
	var text := message_input.text.strip_edges()
	if text == "":
		return
	hub.send("SendMessage", [text])
	message_input.clear()


func _on_back_pressed() -> void:
	hub.stop()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_receive_message(user: String, text: String, sent_at_unix_ms: int) -> void:
	_append_message(user, text, sent_at_unix_ms)


func _on_user_joined(user: String) -> void:
	_append_system("→ %s joined" % user)


func _on_user_left(user: String) -> void:
	_append_system("← %s left" % user)


func _append_message(user: String, text: String, sent_at_unix_ms: int) -> void:
	var time_str := _format_time(sent_at_unix_ms)
	messages_log.append_text("[color=gray]%s[/color] [b]%s[/b]: %s\n" % [time_str, user, text])


func _append_system(text: String) -> void:
	messages_log.append_text("[color=#888]%s[/color]\n" % text)


func _set_status(text: String) -> void:
	status_label.text = text


func _set_chat_enabled(enabled: bool) -> void:
	username_input.editable = not enabled
	join_button.disabled = enabled
	message_input.editable = enabled
	send_button.disabled = not enabled


func _format_time(unix_ms: int) -> String:
	if unix_ms <= 0:
		return ""
	var t := Time.get_datetime_dict_from_unix_time(int(unix_ms / 1000))
	return "%02d:%02d:%02d" % [t.hour, t.minute, t.second]
