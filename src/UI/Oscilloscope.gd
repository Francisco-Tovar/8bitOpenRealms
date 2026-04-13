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
	
	var player = get_tree().get_nodes_in_group("player").front()
	if not player: return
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
