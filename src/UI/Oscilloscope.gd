extends Control

var _active_chunks: Dictionary = {}
const LCD_FONT = preload("res://src/Assets/Fonts/DSEG7-Classic/DSEG7Classic-Regular.ttf")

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
	
	# --- DRAW BOSS ARENA (MEGASTRUCTURE) ---
	if WorldManager and WorldManager.boss_arena_planned:
		var boss_color = Color.GOLD
		var found_centers = [] # Para no dibujar 4 veces el mismo ID
		
		for pos in WorldManager.chunk_memory:
			var data = WorldManager.chunk_memory[pos]
			if typeof(data) == TYPE_DICTIONARY and data.get("is_boss_arena", false):
				var arena_id = data.get("arena_id", "")
				if found_centers.has(arena_id): continue
				
				# Calculamos el centro aproximado de la megastructura de 2x2
				# Como el Boss es 2x2, el centro real está entre los 4 chunks
				var world_pos = Vector2(pos.x * 256 + 256, pos.y * 256 + 256)
				
				var diff = world_pos - player_pos
				var raw_pos = center + (diff * scale_factor)
				var dist = raw_pos.distance_to(center)
				var is_clamped = dist > radar_radius
				
				var draw_pos = raw_pos
				if is_clamped:
					var dir = (raw_pos - center).normalized()
					draw_pos = center + dir * radar_radius
				
				# Dibujar marcador de Boss
				_draw_boss_marker(draw_pos, boss_color, is_clamped)
				found_centers.append(arena_id)
	
	# Draw Elite tracking
	var elites = get_tree().get_nodes_in_group("elites")
	
	for elite in elites:
		var diff = elite.global_position - player_pos
		var raw_pos = center + (diff * scale_factor)
		
		var dist = raw_pos.distance_to(center)
		var is_clamped = dist > radar_radius
		
		var draw_pos = raw_pos
		if is_clamped:
			var dir = (raw_pos - center).normalized()
			draw_pos = center + dir * radar_radius
		
		_draw_elite_marker(draw_pos, Color.RED if not is_clamped else Color(1, 0, 0, 0.8))
	
	# Draw Elite Rooms (Potential Locations)
	# 1. Active Loaded Rooms
	var elite_rooms = get_tree().get_nodes_in_group("elite_rooms")
	for room in elite_rooms:
		# If elite is already defeated in this chunk, don't show the skull anymore
		if "elite_defeated_in_chunk" in room and room.elite_defeated_in_chunk:
			continue
			
		var has_nearby_elite = false
		for elite in elites:
			if elite.global_position.distance_to(room.global_position + Vector2(128, 128)) < 150:
				has_nearby_elite = true
				break
		if has_nearby_elite: continue
		
		_draw_radar_marker(room.global_position + Vector2(128, 128), player_pos, scale_factor, radar_radius, center, Color.RED)

	# 2. UNLOADED Rooms from memory (Deep Scan)
	if WorldManager:
		for pos in WorldManager.chunk_memory:
			var data = WorldManager.chunk_memory[pos]
			if typeof(data) == TYPE_DICTIONARY and data.get("is_elite_room", false):
				# Only draw if not already defeated in that specific chunk
				if data.get("elite_defeated_in_chunk", false): continue
				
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

func _draw_boss_marker(pos: Vector2, color: Color, is_clamped: bool):
	var blink = 0.6 + sin(Time.get_ticks_msec() * 0.01) * 0.4
	var final_color = color
	final_color.a = blink
	
	if is_clamped:
		# Flecha o triángulo apuntando hacia el Boss en el borde
		var dir = (pos - (size/2.0)).normalized()
		var points = PackedVector2Array([
			pos,
			pos - dir.rotated(0.5) * 10,
			pos - dir.rotated(-0.5) * 10
		])
		draw_colored_polygon(points, final_color)
	else:
		# Un rombo grande y parpadeante si estás cerca
		var size_m = 8.0
		var points = PackedVector2Array([
			pos + Vector2(0, -size_m),
			pos + Vector2(size_m, 0),
			pos + Vector2(0, size_m),
			pos - Vector2(size_m, 0)
		])
		draw_colored_polygon(points, final_color)
		draw_string(LCD_FONT, pos + Vector2(12, 5), "BOSS", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, final_color)

func _draw_radar_marker(world_pos: Vector2, player_pos: Vector2, scale_factor: float, radius: float, center: Vector2, color: Color):
	var diff = world_pos - player_pos
	var raw_pos = center + (diff * scale_factor)
	var dist = raw_pos.distance_to(center)
	var is_clamped = dist > radius
	
	var draw_pos = raw_pos
	if is_clamped:
		var dir = (raw_pos - center).normalized()
		draw_pos = center + dir * radius
	
	_draw_elite_marker(draw_pos, color)

func _draw_elite_marker(pos: Vector2, color: Color):
	# User requested a larger than normal dot instead of a skull
	draw_circle(pos, 5, color)
	draw_circle(pos, 6, Color(0, 0, 0, 0.4)) # Slight shadow/outline for visibility
