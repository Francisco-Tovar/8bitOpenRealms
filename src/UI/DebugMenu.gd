extends CanvasLayer

@onready var panel = $Control/Panel
@onready var god_mode_btn = $Control/Panel/VBoxContainer/GodModeBtn
@onready var spawn_boss_btn = $Control/Panel/VBoxContainer/SpawnBossBtn
@onready var light_mode_btn = $Control/Panel/VBoxContainer/LightModeBtn
@onready var grid_lines_btn = $Control/Panel/VBoxContainer/GridLinesBtn

var full_light_active: bool = false
var grid_lines_active: bool = false
var original_modulate_color: Color = Color(0.05, 0.05, 0.08, 1)

func _ready():
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS # Keep working when game is paused

func _input(event):
	if event is InputEventKey and event.keycode == KEY_F12 and event.pressed and not event.echo:
		toggle_menu()

func toggle_menu():
	visible = !visible
	get_tree().paused = visible
	
	if visible:
		# Update button states
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			var god_on = players[0].get("debug_invulnerable")
			god_mode_btn.text = "God Mode: " + ("ON" if god_on else "OFF")
			
		light_mode_btn.text = "Full Light: " + ("ON" if full_light_active else "OFF")
		grid_lines_btn.text = "Grid Lines: " + ("ON" if grid_lines_active else "OFF")
	else:
		pass

func _on_god_mode_btn_pressed():
	var players = get_tree().get_nodes_in_group("player")
	for p in players:
		if "debug_invulnerable" in p:
			p.debug_invulnerable = !p.debug_invulnerable
			god_mode_btn.text = "God Mode: " + ("ON" if p.debug_invulnerable else "OFF")
			
			if StatBus:
				StatBus.spawn_text.emit(p.global_position, "GOD MODE " + ("ON" if p.debug_invulnerable else "OFF"), Color.GOLD, true)

func _on_spawn_boss_btn_pressed():
	if WorldManager:
		WorldManager.defeated_elites_count = 3
		# This is a bit of a hack, but let's try to force the check
		if WorldManager.has_method("_check_boss_arena_spawn"):
			WorldManager._check_boss_arena_spawn()
		
		toggle_menu()
		
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0 and StatBus:
			StatBus.spawn_text.emit(players[0].global_position, "BOSS SPAWN TRIGGERED!", Color.RED, true)

func _on_light_mode_btn_pressed():
	full_light_active = !full_light_active
	light_mode_btn.text = "Full Light: " + ("ON" if full_light_active else "OFF")
	
	# Find CanvasModulate
	var modulate_node = get_tree().get_root().find_child("CanvasModulate", true, false)
	if modulate_node:
		if full_light_active:
			modulate_node.color = Color(1.0, 1.0, 1.0, 1.0)
		else:
			modulate_node.color = original_modulate_color
			
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and StatBus:
		StatBus.spawn_text.emit(players[0].global_position, "LIGHT: " + ("ON" if full_light_active else "OFF"), Color.YELLOW, true)

func _on_grid_lines_btn_pressed():
	grid_lines_active = !grid_lines_active
	grid_lines_btn.text = "Grid Lines: " + ("ON" if grid_lines_active else "OFF")
	
	if WorldManager and WorldManager.active_chunks:
		for p in WorldManager.active_chunks:
			var chunk = WorldManager.active_chunks[p]
			if chunk.has_node("GridLineX"): chunk.get_node("GridLineX").visible = grid_lines_active
			if chunk.has_node("GridLineY"): chunk.get_node("GridLineY").visible = grid_lines_active
			
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and StatBus:
		StatBus.spawn_text.emit(players[0].global_position, "GRID: " + ("ON" if grid_lines_active else "OFF"), Color.AQUA, true)

func _on_close_btn_pressed():
	toggle_menu()
