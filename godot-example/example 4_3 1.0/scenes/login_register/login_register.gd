extends Control

## Login/Register demo. Demonstrates:
##  1. Anonymous connection used to call Register / Login (no auth required).
##  2. Reconnecting with the JWT in the access_token query param to call an
##     [Authorize]-protected hub method (WhoAmI).


const SERVER_URL := "ws://localhost:5189/authHub"

@onready var username_input: LineEdit = $VBox/Form/UsernameInput
@onready var password_input: LineEdit = $VBox/Form/PasswordInput
@onready var login_button: Button = $VBox/Buttons/LoginButton
@onready var register_button: Button = $VBox/Buttons/RegisterButton
@onready var whoami_button: Button = $VBox/Buttons/WhoAmIButton
@onready var logout_button: Button = $VBox/Buttons/LogoutButton
@onready var status_label: Label = $VBox/StatusLabel
@onready var token_label: Label = $VBox/TokenLabel
@onready var back_button: Button = $VBox/BackButton

var hub: HubConnection
var _token: String = ""
var _username: String = ""


func _ready() -> void:
	login_button.pressed.connect(_on_login_pressed)
	register_button.pressed.connect(_on_register_pressed)
	whoami_button.pressed.connect(_on_whoami_pressed)
	logout_button.pressed.connect(_on_logout_pressed)
	back_button.pressed.connect(_on_back_pressed)

	_set_authed_ui(false)
	_open_connection("")


func _open_connection(token: String) -> void:
	if hub != null:
		hub.stop()
		hub.queue_free()
		hub = null

	hub = HubConnection.new()
	hub.debug_mode(true)
	add_child(hub)
	hub.connected.connect(_on_connected)
	hub.disconnected.connect(_on_disconnected)
	hub.error_occurred.connect(_on_error)
	hub.on("AuthenticatedAs", func(authed_name: String): _set_status("Server greeted authenticated user: " + authed_name))

	_set_status("Connecting to %s ..." % SERVER_URL)
	hub.connect_to_url(SERVER_URL, token)


func _on_connected() -> void:
	if _token == "":
		_set_status("Connected (anonymous). Register or log in.")
	else:
		_set_status("Connected as %s." % _username)


func _on_disconnected() -> void:
	_set_status("Disconnected.")


func _on_error(msg: String) -> void:
	_set_status("⚠️ " + msg)


func _on_register_pressed() -> void:
	await _do_auth("Register")


func _on_login_pressed() -> void:
	await _do_auth("Login")


func _do_auth(method: String) -> void:
	var u := username_input.text.strip_edges()
	var p := password_input.text
	if u == "" or p == "":
		_set_status("Enter username and password.")
		return

	login_button.disabled = true
	register_button.disabled = true
	_set_status("%s ..." % method)

	var result: Variant = await hub.invoke(method, [u, p])
	login_button.disabled = false
	register_button.disabled = false

	if not result is Dictionary:
		return

	if not result.get("success", false):
		_set_status("%s failed: %s" % [method, result.get("error", "(unknown)")])
		return

	_token = result.get("token", "")
	_username = result.get("username", u)
	_set_authed_ui(true)
	token_label.text = "Token: " + _token.substr(0, 32) + "…"
	_set_status("%s OK. Reconnecting with token..." % method)

	# Reopen the connection authenticated. ASP.NET Core SignalR reads the
	# token from ?access_token=... on the WebSocket upgrade.
	_open_connection(_token)


func _on_whoami_pressed() -> void:
	if _token == "":
		_set_status("Log in first.")
		return
	var who: Variant = await hub.invoke("WhoAmI", [])
	if who == null:
		return
	_set_status("WhoAmI → %s" % str(who))


func _on_logout_pressed() -> void:
	_token = ""
	_username = ""
	token_label.text = ""
	_set_authed_ui(false)
	_open_connection("")


func _on_back_pressed() -> void:
	if hub != null:
		hub.stop()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _set_status(text: String) -> void:
	status_label.text = text


func _set_authed_ui(authed: bool) -> void:
	username_input.editable = not authed
	password_input.editable = not authed
	login_button.disabled = authed
	register_button.disabled = authed
	whoami_button.disabled = not authed
	logout_button.disabled = not authed
