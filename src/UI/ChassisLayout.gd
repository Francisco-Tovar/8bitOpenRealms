extends Control

var tex_off = load("res://src/Assets/switchOFF.png")
var tex_on = load("res://src/Assets/switchON.png")

@onready var hp_meter = $VUMeter_HP
@onready var stamina_meter = $VUMeter_Stamina
@onready var ammo_container = $AmmoBox/AmmoGrid
var artifact_tween: Tween = null
var r_press_time: int = 0
var r_triggered: bool = false
var _abandon_confirm_pending: bool = false
var _abandon_confirm_timer: float = 0.0
var hp_label: Label = null
var _stat_font: SystemFont = null
var _cached_perks: Array = []
@onready var progression_label = $ProgressionLabel

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Enable mouse pass-through to let 2D world picking work!
	mouse_filter = Control.MOUSE_FILTER_PASS
	if has_node("ChassisTexture"):
		$ChassisTexture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		
	_stat_font = SystemFont.new()
	_stat_font.font_names = PackedStringArray(["Calibri", "Arial", "sans-serif"])
	for i in range(1, 7):
		var l = get_node_or_null("perk" + str(i))
		if l:
			l.add_theme_color_override("font_color", Color.BLACK)
			l.add_theme_font_override("font", _stat_font)
			l.add_theme_font_size_override("font_size", 16)

	if StatBus:
		StatBus.hp_changed.connect(_on_hp_changed)
		StatBus.mp_changed.connect(_on_mp_changed)
		StatBus.stats_updated.connect(_on_stats_updated)
		StatBus.gold_changed.connect(_on_gold_changed)
		StatBus.artifact_equipped.connect(_on_artifact_equipped)
		StatBus.session_fail.connect(func(): _on_artifact_equipped(false))
		StatBus.map_updated.connect(_on_map_updated)
		StatBus.perks_updated.connect(_on_perks_updated)
	

	
	# Add numeric HP Label
	hp_label = Label.new()
	hp_label.name = "NumericHP"
	hp_label.add_theme_font_override("font", preload("res://src/Assets/Fonts/DSEG7-Classic/DSEG7Classic-Bold.ttf"))
	hp_label.add_theme_font_size_override("font_size", 14)
	hp_label.add_theme_color_override("font_color", Color.RED)
	hp_label.position = Vector2(hp_meter.position.x + 5, hp_meter.position.y + 40)
	add_child(hp_label)

	# Programmatically instance and add the TooltipUI overlay at the very end
	var tooltip_scene = preload("res://src/UI/TooltipUI.tscn")
	var tooltip_inst = tooltip_scene.instantiate()
	add_child(tooltip_inst)
	move_child(tooltip_inst, -1)

func _unhandled_input(event):
	if event is InputEventKey and not event.echo:
		if event.physical_keycode == KEY_ESCAPE and event.pressed:
			if has_node("PowerButton"):
				var pb = $PowerButton
				pb.button_pressed = not pb.button_pressed
			
			# Toggle Pause
			get_tree().paused = not get_tree().paused
			if has_node("PauseOverlay"):
				$PauseOverlay.visible = get_tree().paused
			get_viewport().set_input_as_handled()
			
		elif event.physical_keycode == KEY_R:
			if has_node("ResetButton"):
				var rb = $ResetButton
				rb.button_pressed = event.pressed
			
			if event.pressed:
				if r_press_time == 0:
					r_press_time = Time.get_ticks_msec()
					r_triggered = false
			else:
				if r_press_time > 0 and not r_triggered:
					var hold_time = Time.get_ticks_msec() - r_press_time
					r_press_time = 0
					
					# Short press (< 3s): require double-tap confirmation, then ABANDON run WITHOUT saving session loot/XP
					if hold_time < 3000:
						if not _abandon_confirm_pending:
							_abandon_confirm_pending = true
							_abandon_confirm_timer = 3.0
							var players = get_tree().get_nodes_in_group("player")
							if players.size() > 0 and StatBus:
								StatBus.spawn_text.emit(players[0].global_position, "PRESS R AGAIN TO ABANDON RUN (LOOT LOST)", Color.ORANGE, true)
							get_viewport().set_input_as_handled()
							return
						else:
							_abandon_confirm_pending = false
							_abandon_confirm_timer = 0.0
							_abandon_run_to_lobby()
							get_viewport().set_input_as_handled()
							return
				
				# If we released after a trigger or normally, reset timer
				r_press_time = 0
				r_triggered = false
			
			get_viewport().set_input_as_handled()

func _on_hp_changed(current: float, max_val: float):
	hp_meter.set_value(current, max_val)
	if hp_label:
		hp_label.text = "%d/%d" % [int(ceil(max(0.0, current))), int(round(max_val))]
	
	# Update calibration labels (Search in scene)
	var l100 = get_node_or_null("HP_Calib_100")
	if l100:
		l100.text = str(int(max_val))
		get_node("HP_Calib_75").text = str(int(max_val * 0.75))
		get_node("HP_Calib_50").text = str(int(max_val * 0.50))
		get_node("HP_Calib_25").text = str(int(max_val * 0.25))

func _on_stats_updated(att: int, def: int, spd: int, dex: int, vit: int, wis: int):
	var stats_text = [
		"%s: %d" % [Attributes.main_of().left(3).to_upper(), att],
		"DEF: %d" % def,
		"SPD: %d" % spd,
		"AGI: %d" % dex,
		"VIT: %d" % vit,
		"SPI: %d" % wis
	]
	for i in range(stats_text.size()):
		var l = get_node_or_null("perk" + str(i + 1))
		if l:
			l.text = stats_text[i]

func _on_mp_changed(current, max_val):
	stamina_meter.set_value(current, max_val)

func _on_artifact_equipped(is_equipped: bool):
	if has_node("ArtifactSwitch"):
		$ArtifactSwitch.texture = tex_on if is_equipped else tex_off

var _current_gold: int = 0

func _on_gold_changed(amount: int):
	_current_gold = amount
	if has_node("GoldDisplay"):
		# Retro style padding with zeros and "G:" prefix
		$GoldDisplay.text = "G: %06d" % amount

func _process(delta):
	if _abandon_confirm_pending:
		_abandon_confirm_timer -= delta
		if _abandon_confirm_timer <= 0.0:
			_abandon_confirm_pending = false
	if WorldManager and has_node("CoordLabel"):
		var players = get_tree().get_nodes_in_group("player")
		if players.is_empty(): return
		var p = players[0]
		var p_pos = p.global_position
		
		var portal_status = "WAITING"
		var portal_coords = "N/A"
		
		if WorldManager.portal_spawned:
			portal_status = "SPAWNED"
			var portals = get_tree().get_nodes_in_group("portals")
			if not portals.is_empty():
				var portal = portals[0]
				portal_coords = "(%.0f, %.0f)" % [portal.global_position.x, portal.global_position.y]
		
		if WorldManager:
			var grid_pos = Vector2i(floor(p_pos.x / 256.0), floor(p_pos.y / 256.0))
			
			var k_count = WorldManager.session_killed_enemies.size()
			var r_count = WorldManager.session_visited_rooms.size()
			var elite_info = "ELITE: K%d/%d R%d/%d" % [k_count, WorldManager.ELITE_GOAL_KILLS, r_count, WorldManager.ELITE_GOAL_ROOMS]
			
			if progression_label:
				var perk_line = ""
				if not _cached_perks.is_empty():
					var names: Array[String] = []
					for pk in _cached_perks:
						var t = str(pk.get("text", ""))
						if t != "":
							names.append(t)
					if not names.is_empty():
						perk_line = "\n" + " · ".join(names)
				progression_label.text = "LVL: %d\nEXP: %d/%d%s" % [p.level, int(p.exp), int(p.exp_required), perk_line]
			
			var flags = ""
			if WorldManager.is_elite_room_tracked(): flags += "[S]"
			if WorldManager.chunk_memory.has("elite_encountered"): 
				flags += "[D]"
				elite_info = "ELITE: DEFEATED"
				
			$CoordLabel.text = "CHUNK: (%d, %d) - %s %s - EXIT: %s @ %s" % [
				grid_pos.x, grid_pos.y,
				elite_info,
				flags,
				portal_status,
				portal_coords
			]
	
	# Handle Long Press Reset (Immediate trigger at 3 seconds)
	if r_press_time > 0 and not r_triggered:
		var current_hold = Time.get_ticks_msec() - r_press_time
		if current_hold >= 3000:
			r_triggered = true
			r_press_time = 0 # Stop timer
			
			print("ChassisLayout: Long Press Reset Detected (3s) - Aborting to Lobby without saving.")
			_abandon_confirm_pending = false
			_abandon_run_to_lobby()

func _abandon_run_to_lobby():
	if BulletManager:
		BulletManager.bullets.clear()
	if WorldManager and WorldManager.has_method("clear_session_state"):
		WorldManager.clear_session_state()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://src/UI/CharacterSelect.tscn")

func _on_map_updated(_chunks):
	pass

func _on_perks_updated(perks: Array):
	_cached_perks = perks
	var l7 = get_node_or_null("perk7")
	if l7:
		l7.add_theme_font_override("font", _stat_font)
		l7.add_theme_font_size_override("font_size", 13)
		if perks.is_empty():
			l7.text = ""
		else:
			var names: Array[String] = []
			for pk in perks:
				var t = str(pk.get("text", ""))
				if t != "":
					names.append(t)
			l7.text = " / ".join(names)
			l7.add_theme_color_override("font_color", Color.BLACK)

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return (data is Dictionary) and data.has("item")

func _drop_data(_at_position: Vector2, data: Variant):
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		var player = players[0]
		var item = data["item"]
		var is_equip = data["is_equip"]
		var idx = data["idx"]
		
		if player.has_method("drop_item_on_floor"):
			player.drop_item_on_floor(item, is_equip, idx)
