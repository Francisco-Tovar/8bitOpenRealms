extends Node

const WARRIOR_SCENE := preload("res://src/Player/Warrior.tscn")

func _ready() -> void:
	if WorldManager:
		WorldManager.enabled = true
	if StatBus:
		StatBus.selected_character = str(WorldManager.resumed_run().get("job", Camp.job()))

	# Enable viewport physics mouse picking for 2D floor hover signals!
	var viewport: SubViewport = $GameLayer/TubeContainer/GameViewport
	viewport.physics_object_picking = true
	viewport.handle_input_locally = true
	$GameLayer/TubeContainer.mouse_filter = Control.MOUSE_FILTER_PASS

	var world_root: Node = $GameLayer/TubeContainer/GameViewport/WorldRoot
	var player: PlayerBase = WARRIOR_SCENE.instantiate() as PlayerBase
	player.name = "Player"
	player.position = Vector2(240, 180)

	# The first rooms fill up the moment he appears, so their enemies need his real level already
	var run := WorldManager.resumed_run()
	if SaveManager:
		player.level = int(run["hero"].get("level", 1)) if not run.is_empty() else int(SaveManager.load_character(Job.now()).get("level", 1))
	if not run.is_empty():
		player.position = run["position"]
	world_root.add_child(player)

	# Apply Warrior save AFTER _ready() runs (deferred) so class stat overrides in _ready() don't wipe saved data
	_load_hero.call_deferred(player)

func _load_hero(player: PlayerBase) -> void:
	var run := WorldManager.resumed_run()
	if not run.is_empty():
		SaveManager.unpack(run["hero"], player)
		player.hp = clampf(run["hp"], 1.0, player.max_hp)
		player.mp = clampf(run["mp"], 0.0, player.max_mp)
		player.iframe_timer = 2.0 # Time to look around
		player.powers.risen = run.get("risen", false)
		WorldManager.finish_resume()
	elif SaveManager:
		SaveManager.apply_save(Job.now(), player)
	# The HUD first drew itself with level 1 defaults
	$UILayer/SoulHUD.refresh_after_load()
