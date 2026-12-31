extends Node

const WARRIOR_SCENE := preload("res://src/Player/Warrior.tscn")

func _ready() -> void:
	if WorldManager:
		WorldManager.enabled = true
	if StatBus:
		StatBus.selected_character = "Warrior"

	# Enable viewport physics mouse picking for 2D floor hover signals!
	var viewport: SubViewport = $GameLayer/TubeContainer/GameViewport
	viewport.physics_object_picking = true
	viewport.handle_input_locally = true
	$GameLayer/TubeContainer.mouse_filter = Control.MOUSE_FILTER_PASS

	var world_root: Node = $GameLayer/TubeContainer/GameViewport/WorldRoot
	var player: PlayerBase = WARRIOR_SCENE.instantiate() as PlayerBase
	player.name = "Player"
	player.position = Vector2(240, 180)

	world_root.add_child(player)

	# Apply Warrior save AFTER _ready() runs (deferred) so class stat overrides in _ready() don't wipe saved data
	if SaveManager:
		SaveManager.apply_save.call_deferred("Warrior", player)
