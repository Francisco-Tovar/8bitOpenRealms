extends Control

var main_scene = "res://src/UI/CharacterSelect.tscn"

func _ready():
	# Focus the first button automatically
	if has_node("VBoxContainer/NewGameBtn"):
		$VBoxContainer/NewGameBtn.grab_focus()

func _on_new_game_pressed():
	get_tree().change_scene_to_file(main_scene)

func _on_load_game_pressed():
	print("Load Game not implemented yet!")

func _on_options_pressed():
	print("Options not implemented yet!")

func _on_quit_pressed():
	get_tree().quit()
