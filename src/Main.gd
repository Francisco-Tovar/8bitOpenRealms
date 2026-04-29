extends Node

func _ready():
	if WorldManager:
		WorldManager.enabled = true
		
	var world_root = $GameLayer/TubeContainer/GameViewport/WorldRoot
	var player_scene
	
	if StatBus and StatBus.selected_character == "Knight":
		player_scene = preload("res://src/Player/Knight.tscn")
	else:
		player_scene = preload("res://src/Player/Warrior.tscn")
		
	var player = player_scene.instantiate()
	player.name = "Player" # Crucial for group/path expectations
	player.position = Vector2(240, 180)
	
	# Insert player at the right index (e.g., above background elements)
	# Usually adding as child is fine since z_index handles sorting
	world_root.add_child(player)
