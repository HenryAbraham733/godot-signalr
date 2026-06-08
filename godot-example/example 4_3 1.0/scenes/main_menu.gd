extends Control

## Demo launcher. Each button opens a scene that shows one usage pattern
## of the GDSignalR addon.


func _on_chat_room_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/chat_room/chat_room.tscn")


func _on_guess_word_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/guess_word/guess_word.tscn")


func _on_login_register_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/login_register/login_register.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
