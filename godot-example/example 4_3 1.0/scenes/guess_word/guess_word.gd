extends Control

## Guess-the-word demo. Demonstrates request/response with structured payloads:
## the server replies with a Dictionary describing the new game state, and the
## client uses await to chain UI updates.


const SERVER_URL := "ws://localhost:5188/guessHub"

@onready var mask_label: Label = $VBox/MaskLabel
@onready var reveal_label: Label = $VBox/RevealLabel
@onready var guessed_label: Label = $VBox/GuessedLabel
@onready var wrong_label: Label = $VBox/WrongLabel
@onready var status_label: Label = $VBox/StatusLabel
@onready var letter_input: LineEdit = $VBox/GuessRow/LetterInput
@onready var guess_button: Button = $VBox/GuessRow/GuessButton
@onready var new_game_button: Button = $VBox/NewGameButton
@onready var back_button: Button = $VBox/BackButton

var hub: HubConnection
var _has_active_game: bool = false


func _ready() -> void:
	hub = HubConnection.new()
	hub.debug_mode(true)
	add_child(hub)

	hub.connected.connect(_on_connected)
	hub.disconnected.connect(_on_disconnected)
	hub.error_occurred.connect(_on_error)

	guess_button.pressed.connect(_on_guess_pressed)
	letter_input.text_submitted.connect(func(_t): _on_guess_pressed())
	new_game_button.pressed.connect(_on_new_game_pressed)
	back_button.pressed.connect(_on_back_pressed)

	_set_status("Connecting to %s ..." % SERVER_URL)
	_set_game_enabled(false)
	hub.connect_to_url(SERVER_URL)


func _on_connected() -> void:
	_set_status("Connected. Press 'New Game' to start.")
	new_game_button.disabled = false


func _on_disconnected() -> void:
	_set_status("Disconnected.")
	_set_game_enabled(false)
	new_game_button.disabled = true


func _on_error(msg: String) -> void:
	_set_status("⚠️ " + msg)


func _on_new_game_pressed() -> void:
	new_game_button.disabled = true
	_set_status("Starting new game...")

	var state: Variant = await hub.invoke("NewGame", [])
	if not state is Dictionary:
		new_game_button.disabled = false
		return

	_has_active_game = true
	_apply_state(state)
	_set_status("Guess a letter.")
	_set_game_enabled(true)
	new_game_button.disabled = true
	letter_input.grab_focus()


func _on_guess_pressed() -> void:
	if not _has_active_game:
		return

	var letter := letter_input.text.strip_edges().to_lower()
	letter_input.clear()
	if letter.length() != 1:
		_set_status("Enter a single letter.")
		return

	guess_button.disabled = true
	var response: Variant = await hub.invoke("Guess", [letter])
	guess_button.disabled = false

	if not response is Dictionary:
		# invoke() returned null — error_occurred already fired.
		return

	var status: String = response.get("status", "")
	var state: Dictionary = response.get("state", {})
	_apply_state(state)

	match status:
		"Correct":
			_set_status("✓ '%s' is in the word." % letter)
		"Wrong":
			_set_status("✗ '%s' is not in the word." % letter)
		"AlreadyGuessed":
			_set_status("You already guessed '%s'." % letter)
		"Won":
			_set_status("🎉 You won!")
			_end_game()
		"Lost":
			_set_status("💀 Out of guesses. Game over.")
			_end_game()


func _on_back_pressed() -> void:
	hub.stop()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _apply_state(state: Dictionary) -> void:
	# Render mask with spaces between characters for readability.
	var mask: String = state.get("mask", "")
	var spaced := ""
	for i in mask.length():
		spaced += mask[i]
		if i < mask.length() - 1:
			spaced += " "
	mask_label.text = spaced

	var guessed: Array = state.get("guessed", [])
	if guessed.size() > 0:
		guessed_label.text = "Guessed: " + ", ".join(guessed)
	else:
		guessed_label.text = "Guessed: —"

	var wrong: int = int(state.get("wrongCount", 0))
	var allowed: int = int(state.get("wrongAllowed", 6))
	wrong_label.text = "Wrong: %d / %d" % [wrong, allowed]

	var reveal: Variant = state.get("reveal")
	reveal_label.text = ("Word was: " + str(reveal)) if reveal != null else ""


func _end_game() -> void:
	_has_active_game = false
	_set_game_enabled(false)
	new_game_button.disabled = false


func _set_status(text: String) -> void:
	status_label.text = text


func _set_game_enabled(enabled: bool) -> void:
	letter_input.editable = enabled
	guess_button.disabled = not enabled
