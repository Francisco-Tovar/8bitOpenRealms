extends Control

var _active_chunks: Dictionary = {}
const LCD_FONT = preload("res://src/Assets/fonts/DSEG7-Classic/DSEG7Classic-Regular.ttf")

func _ready() -> void:
	if StatBus:
		StatBus.map_updated.connect(_on_map_updated)

func _on_map_updated(chunks: Dictionary) -> void:
	_active_chunks = chunks
	queue_redraw()

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var center = size / 2.0
	var scale_factor = 40.0 / 256.0 # 40 pixels on radar = 1 full chunk (256px)
	var radar_radius = 100.0 # Match the circle texture on the chasis
	
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty(): return
	var player = players[0]
	var player_pos = player.global_position
	
	# Draw Enemies (Red Dots)
	var enemies = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		var diff = enemy.global_position - player_pos
		var draw_pos = center + (diff * scale_factor)
		
		# Only draw if within the circular radar
		if draw_pos.distance_to(center) < radar_radius:
			draw_circle(draw_pos, 2, Color.RED)
			
	# Draw Potions (Lime Dots)
	var potions = get_tree().get_nodes_in_group("potions")
	for potion in potions:
		var diff = potion.global_position - player_pos
		var draw_pos = center + (diff * scale_factor)
		if draw_pos.distance_to(center) < radar_radius:
			draw_circle(draw_pos, 2, Color.LIME_GREEN)

	# Draw Gold (Yellow Dots)
	var gold_items = get_tree().get_nodes_in_group("gold")
	for coin in gold_items:
		var diff = coin.global_position - player_pos
		var draw_pos = center + (diff * scale_factor)
		if draw_pos.distance_to(center) < radar_radius:
			draw_circle(draw_pos, 2, Color.GOLD)
	
	# Draw Boss tracking
	var bosses = get_tree().get_nodes_in_group("bosses")
	var boss_defeated = WorldManager.chunk_memory.has("boss_encountered") if WorldManager else false
	
	for boss in bosses:
		var diff = boss.global_position - player_pos
		var raw_pos = center + (diff * scale_factor)
		
		var dist = raw_pos.distance_to(center)
		var is_clamped = dist > radar_radius
		
		var draw_pos = raw_pos
		if is_clamped:
			var dir = (raw_pos - center).normalized()
			draw_pos = center + dir * radar_radius
		
		_draw_skull(draw_pos, Color.RED if not is_clamped else Color(1, 0, 0, 0.8))
	
	# Draw Boss Rooms (Potential Locations)
	# 1. Active Loaded Rooms
	var boss_rooms = get_tree().get_nodes_in_group("boss_rooms")
	for room in boss_rooms:
		# If boss is already defeated in this chunk, don't show the skull anymore
		if "boss_defeated_in_chunk" in room and room.boss_defeated_in_chunk:
			continue
			
		var has_nearby_boss = false
		for boss in bosses:
			if boss.global_position.distance_to(room.global_position + Vector2(128, 128)) < 150:
				has_nearby_boss = true
				break
		if has_nearby_boss: continue
		
		_draw_radar_marker(room.global_position + Vector2(128, 128), player_pos, scale_factor, radar_radius, center, Color.RED)

	# 2. UNLOADED Rooms from memory (Deep Scan)
	if WorldManager:
		for pos in WorldManager.chunk_memory:
			var data = WorldManager.chunk_memory[pos]
			if typeof(data) == TYPE_DICTIONARY and data.get("is_boss_room", false):
				# Only draw if not already defeated in that specific chunk
				if data.get("boss_defeated_in_chunk", false): continue
				
				# Only draw if not already active to avoid duplicates
				var is_active = false
				for active_pos in WorldManager.active_chunks:
					if active_pos == pos: 
						is_active = true
						break
				
				if not is_active:
					var world_pos = Vector2(pos.x * 256 + 128, pos.y * 256 + 128)
					_draw_radar_marker(world_pos, player_pos, scale_factor, radar_radius, center, Color(0.9, 0, 0, 0.6))

	
	# Draw portal tracking
	if WorldManager and WorldManager.portal_spawned:
		var portal = get_tree().get_nodes_in_group("portals").front()
		if portal:
			var diff = portal.global_position - player_pos
			var raw_pos = center + (diff * scale_factor)
			
			var dist = raw_pos.distance_to(center)
			var is_clamped = dist > radar_radius
			var blink = 0.5 + sin(Time.get_ticks_msec() * 0.01) * 0.5
			
			if is_clamped:
				# Calculate position on the circle edge
				var dir = (raw_pos - center).normalized()
				var edge_pos = center + dir * radar_radius
				draw_circle(edge_pos, 4, Color(0, 1, 1, blink))
			else:
				draw_rect(Rect2(raw_pos - Vector2(4,4), Vector2(8, 8)), Color.CYAN)
				draw_string(LCD_FONT, raw_pos + Vector2(10, 0), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.CYAN)

	# Draw player (The Radar Sweep Heartbeat)
	var p_pulse = 0.8 + sin(Time.get_ticks_msec() * 0.005) * 0.2
	draw_circle(center, 3, Color(1, 1, 1, p_pulse))
	draw_circle(center, 7, Color(1, 1, 1, p_pulse * 0.3))

func _draw_radar_marker(world_pos: Vector2, player_pos: Vector2, scale_factor: float, radius: float, center: Vector2, color: Color):
	var diff = world_pos - player_pos
	var raw_pos = center + (diff * scale_factor)
	var dist = raw_pos.distance_to(center)
	var is_clamped = dist > radius
	
	var draw_pos = raw_pos
	if is_clamped:
		var dir = (raw_pos - center).normalized()
		draw_pos = center + dir * radius
	
	_draw_skull(draw_pos, color)

func _draw_skull(pos: Vector2, color: Color):
	# Draw a simple tactical skull icon (Larger 2.0x)
	# 1. Cranium
	draw_circle(pos - Vector2(0, 4), 7, color)
	draw_circle(pos - Vector2(0, 4), 8, Color(0,0,0,0.5)) # Shadow outline
	
	# 2. Jaw/Teeth
	draw_rect(Rect2(pos + Vector2(-4, 0), Vector2(8, 6)), color)
	
	# 3. Eyes (cutouts) - Scaled up for visibility
	draw_rect(Rect2(pos + Vector2(-4, -6), Vector2(3, 3)), Color.BLACK)
	draw_rect(Rect2(pos + Vector2(1, -6), Vector2(3, 3)), Color.BLACK)
