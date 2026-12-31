extends Node

func _ready():
	if WorldManager:
		WorldManager.enabled = true
		
	# Enable viewport physics mouse picking for 2D floor hover signals!
	var viewport = $GameLayer/TubeContainer/GameViewport
	viewport.physics_object_picking = true
	viewport.handle_input_locally = true
	$GameLayer/TubeContainer.mouse_filter = Control.MOUSE_FILTER_PASS
		
	var world_root = $GameLayer/TubeContainer/GameViewport/WorldRoot
	var char_name: String = StatBus.selected_character if (StatBus and StatBus.selected_character != "") else "Warrior"
	var player_scene = preload("res://src/Player/Warrior.tscn") if char_name == "Warrior" else preload("res://src/Player/Knight.tscn")

	var player = player_scene.instantiate()
	player.name = "Player"
	player.position = Vector2(240, 180)

	world_root.add_child(player)

	# Apply save AFTER _ready() runs (deferred) so class stat overrides in _ready() don't wipe saved data
	if SaveManager:
		SaveManager.apply_save.call_deferred(char_name, player)
