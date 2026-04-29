extends Node

func _ready():
	if WorldManager:
		WorldManager.enabled = true
		
	var world_root = $GameLayer/TubeContainer/GameViewport/WorldRoot
	var char_name: String = StatBus.selected_character if StatBus else "Warrior"
	var player_scene

	if char_name == "Knight":
		player_scene = preload("res://src/Player/Knight.tscn")
	else:
		player_scene = preload("res://src/Player/Warrior.tscn")

	var player = player_scene.instantiate()
	player.name = "Player"
	player.position = Vector2(240, 180)

	world_root.add_child(player)

	# Apply save AFTER _ready() runs (deferred) so class stat overrides in _ready() don't wipe saved data
	if SaveManager:
		SaveManager.apply_save.call_deferred(char_name, player)
