extends Control

var main_scene = "res://src/Main.tscn"

func _ready():
	if has_node("VBoxContainer/WarriorBtn"):
		$VBoxContainer/WarriorBtn.grab_focus()

func _on_warrior_pressed():
	if StatBus:
		StatBus.selected_character = "Warrior"
	get_tree().change_scene_to_file(main_scene)

func _on_knight_pressed():
	if StatBus:
		StatBus.selected_character = "Knight"
	get_tree().change_scene_to_file(main_scene)

func _on_back_pressed():
	get_tree().change_scene_to_file("res://src/UI/StartScreen.tscn")
