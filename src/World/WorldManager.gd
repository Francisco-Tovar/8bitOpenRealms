extends Node

var chunk_size: float = 256.0
var active_chunks: Dictionary = {}
var chunk_memory: Dictionary = {}
var session_killed_enemies: Array = [] # Global kill list for session persistence
var session_visited_rooms: Array[Vector2i] = [] # Rooms actually entered by player

var chunk_scene: PackedScene = preload("res://src/World/WorldChunk.tscn")
var world_root: Node = null

var current_grid_pos: Vector2i = Vector2i(-9999, -9999)
var first_spawn_done: bool = false
var portal_spawned: bool = false
var portal_instance: Node = null # Persistent instance
var portal_scene = preload("res://src/World/ExtractionPortal.tscn")
var fct_scene = preload("res://src/UI/FloatingText.tscn")
var blood_splash_scene = preload("res://src/Effects/BloodSplash.tscn")
var blood_stain_scene = preload("res://src/Effects/BloodStain.tscn")

var blood_root: Node2D = null
var blood_stain_count: int = 0
const MAX_BLOOD_STAINS = 1000

const BOSS_GOAL_KILLS = 5
const BOSS_GOAL_ROOMS = 5
const EXTRACTION_DISTANCE = 40.0
var world_seed: int = 0
var is_boss_spawned: bool = false

func _ready():
	randomize()
	world_seed = randi()
	print("WorldManager: Session started with Seed: ", world_seed)
	# Set Custom Mouse Cursor (2.0x size)
	var cursor_tex = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0060.png")
	var cursor_img = cursor_tex.get_image()
	cursor_img.resize(32, 32, Image.INTERPOLATE_NEAREST)
	var cursor_final = ImageTexture.create_from_image(cursor_img)
	Input.set_custom_mouse_cursor(cursor_final, Input.CURSOR_ARROW, Vector2(16, 16))
	
	# Attempt to find world root on start
	await get_tree().process_frame
	if not world_root:
		_find_world_root()
		
	if StatBus:
		StatBus.session_win.connect(_on_session_win)
		StatBus.session_fail.connect(_on_session_fail)
		StatBus.spawn_text.connect(_on_spawn_text)
		StatBus.spawn_blood.connect(_on_spawn_blood)
	
	# Initial position sync
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		update_grid(players[0].global_position)

func update_grid(player_pos: Vector2) -> void:
	# Garbage collect bugged portal
	if portal_spawned and is_instance_valid(portal_instance):
		if portal_instance.global_position.x < -1000000:
			portal_instance.queue_free()
			portal_instance = null
			portal_spawned = false

	var new_grid_pos = Vector2i(floor(player_pos.x / chunk_size), floor(player_pos.y / chunk_size))
	
	if new_grid_pos != current_grid_pos or active_chunks.is_empty():
		_find_world_root() 
		if not world_root: return # Wait for world root to be ready before updating pos
		
		current_grid_pos = new_grid_pos
		if not session_visited_rooms.has(current_grid_pos):
			session_visited_rooms.append(current_grid_pos)
			print("WorldManager: Room Discovered: ", current_grid_pos, " | Total Visited: ", session_visited_rooms.size())
		_recalculate_active_chunks()
		_check_extraction_eligibility()

func _recalculate_active_chunks() -> void:
	if not is_instance_valid(world_root):
		return
		
	var required_chunks = []
	
	# 3x3 required chunks
	for x in range(-1, 2):
		for y in range(-1, 2):
			required_chunks.append(current_grid_pos + Vector2i(x, y))
			
	# Unload chunks that are not in the 3x3
	var chunks_to_remove = []
	for pos in active_chunks.keys():
		var chunk_node = active_chunks[pos]
		
		# PERSISTENCE EXEMPTION: Never unload chunks that are BOSS arenas
		if not required_chunks.has(pos) and chunk_node.can_despawn and not chunk_node.is_boss_room:
			# PERSISTENCE: Save state before destruction
			chunk_memory[pos] = chunk_node.get_state()
			
			chunk_node.queue_free()
			chunks_to_remove.append(pos)
		elif not chunk_node.can_despawn or chunk_node.is_boss_room:
			# Keep it in active_chunks regardless of distance
			pass
			
	for pos in chunks_to_remove:
		active_chunks.erase(pos)
		
	var boss_designated_this_pass = false
	# Load required chunks
	for pos in required_chunks:
		if not active_chunks.has(pos):
			var chunk = chunk_scene.instantiate()
			
			# Determine if it's a boss room
			var dist = pos.length()
			
			# Case A: It's already in memory as a boss room
			var was_boss_room = false
			if chunk_memory.has(pos) and chunk_memory[pos].get("is_boss_room", false):
				was_boss_room = true
				chunk.is_boss_room = true
			
			# Case B: New designation
			var spawn_reason = _get_boss_spawn_reason()
			if not was_boss_room and spawn_reason != "" and not boss_designated_this_pass:
				var tracked = is_boss_room_tracked()
				
				# Only designate if no boss is currently being tracked
				if not tracked:
					_clear_all_boss_designations() 
					chunk.is_boss_room = true
					boss_designated_this_pass = true
					is_boss_spawned = true
					# Write to chunk_memory immediately
					if not chunk_memory.has(pos):
						chunk_memory[pos] = {}
					chunk_memory[pos]["is_boss_room"] = true
					chunk_memory[pos]["boss_defeated_in_chunk"] = false
					print("WorldManager: BOSS ARENA DESIGNATED! Reason: ", spawn_reason, " | Pos: ", pos)
			
			world_root.add_child(chunk)
			chunk.initialize(pos)
			
			active_chunks[pos] = chunk
			
			# PERSISTENCE: Apply state if it exists
			if chunk_memory.has(pos):
				chunk.set_state(chunk_memory[pos])
			
			# SAFE SPAWN: If this is the start chunk (0,0), find a valid floor for player
			if pos == Vector2i.ZERO and not first_spawn_done:
				first_spawn_done = true
				_teleport_player_to_safe_zone(chunk)
				
	# FALLBACK: If goal met but no new chunks loaded, promote an existing normal chunk
	if not boss_designated_this_pass:
		var spawn_reason = _get_boss_spawn_reason()
		if spawn_reason != "":
			_promote_existing_chunk_to_boss(spawn_reason)

	if StatBus:
		StatBus.map_updated.emit(active_chunks)

func _promote_existing_chunk_to_boss(spawn_reason: String) -> void:
	# Pick a random non-boss, non-origin active chunk to become the boss arena
	var candidates = []
	for pos in active_chunks:
		var chunk = active_chunks[pos]
		if not chunk.is_boss_room and pos != Vector2i.ZERO:
			candidates.append(pos)
	
	if candidates.is_empty():
		return

	candidates.shuffle()
	var chosen = candidates[0]
	var chunk = active_chunks[chosen]
	
	_clear_all_boss_designations()
	chunk.is_boss_room = true
	chunk.add_to_group("boss_rooms")
	is_boss_spawned = true
	
	if not chunk_memory.has(chosen):
		chunk_memory[chosen] = {}
	chunk_memory[chosen]["is_boss_room"] = true
	chunk_memory[chosen]["boss_defeated_in_chunk"] = false
	
	# Reinitialize the room as a boss arena
	chunk.initialize(chosen)
	
	if StatBus:
		StatBus.map_updated.emit(active_chunks)
	print("WorldManager: BOSS PROMOTED (existing chunk)! Reason: ", spawn_reason, " | Pos: ", chosen)

func _teleport_player_to_safe_zone(chunk: WorldChunk):
	var player = get_tree().get_nodes_in_group("player").front()
	if player:
		player.global_position = chunk.get_first_floor_pos()
		print("WorldManager: Player spawned safely at ", player.global_position)
	else:
		print("WorldManager: ERROR - Player not found in 'player' group!")

func _find_world_root():
	var old_root = world_root
	
	# Try recursive search first
	world_root = get_tree().get_root().find_child("WorldRoot", true, false)
	
	if not world_root:
		# Fallback: check current scene
		if get_tree().current_scene:
			world_root = get_tree().current_scene.find_child("WorldRoot", true, false)
	
	if not world_root:
		# Fallback: look for generic Node2D at specific path
		world_root = get_node_or_null("/root/Main/GameLayer/TubeContainer/GameViewport/WorldRoot")
		
	if world_root:
		if world_root != old_root:
			print("WorldManager: Found NEW WorldRoot at ", world_root.get_path(), ". Resetting world state.")
			active_chunks.clear()
			first_spawn_done = false
	else:
		print("WorldManager: CRITICAL - WorldRoot not found!")

func _check_extraction_eligibility():
	if current_grid_pos == Vector2i(-9999, -9999): return
	
	# Condition: Distancia total recorrida > 40 chunks
	var dist = abs(current_grid_pos.x) + abs(current_grid_pos.y)
	if dist >= 40:
		_spawn_extraction_portal()

func _spawn_extraction_portal():
	if not portal_scene or not world_root: return
	
	var target_pos = Vector2(current_grid_pos.x * 256.0 + 128.0, current_grid_pos.y * 256.0 + 128.0)
	if active_chunks.has(current_grid_pos):
		target_pos = active_chunks[current_grid_pos].get_first_floor_pos()
	
	if is_instance_valid(portal_instance) or portal_spawned:
		return

	var portal = portal_scene.instantiate()
	portal_instance = portal
	portal.global_position = target_pos
	world_root.add_child(portal)
	portal_spawned = true
	print("WorldManager: EXTRACTION PORTAL INITIALIZED at ", target_pos)
	
	if StatBus:
		StatBus.map_updated.emit(active_chunks)
func _on_session_win():
	print("WorldManager: Session Win - Transitioning to Hub.")
	clear_session_state()
	get_tree().change_scene_to_file("res://src/UI/CharacterHub.tscn")

func _on_session_fail():
	print("WorldManager: Session Fail - Clearing state and Resetting.")
	clear_session_state()
	get_tree().change_scene_to_file("res://src/UI/CharacterHub.tscn")

func clear_session_state():
	chunk_memory.clear()
	active_chunks.clear()
	session_killed_enemies.clear()
	session_visited_rooms.clear()
	first_spawn_done = false
	current_grid_pos = Vector2i(-9999, -9999)
	portal_spawned = false
	is_boss_spawned = false
	world_seed = randi()
	print("WorldManager: Session state reset. NEW Seed: ", world_seed)
	print("WorldManager: Session state cleared (Roguelite Reset).")

func mark_boss_as_defeated():
	is_boss_spawned = false
	# Reset counters for the NEXT boss cycle
	session_killed_enemies.clear() 
	session_visited_rooms.clear()
	print("WorldManager: Boss defeated - Counters reset for next cycle.")

func is_boss_room_tracked() -> bool:
	# Check Active Chunks: If a boss is ALIVE, we don't spawn another one
	for p in active_chunks:
		var chunk = active_chunks[p]
		if chunk.is_boss_room and not chunk.boss_defeated_in_chunk:
			return true
		
	# 2. Check Persistent Memory: Is there ANY un-defeated boss room anywhere in the world?
	for p in chunk_memory:
		var data = chunk_memory[p]
		if typeof(data) == TYPE_DICTIONARY and data.get("is_boss_room", false):
			if not data.get("boss_defeated_in_chunk", false):
				return true
			
	
	return false

func _clear_all_boss_designations():
	# 1. Clear Active Chunks
	for p in active_chunks:
		var chunk = active_chunks[p]
		if chunk.is_boss_room:
			chunk.is_boss_room = false
			if chunk.is_in_group("boss_rooms"):
				chunk.remove_from_group("boss_rooms")
				
	# 2. Clear Persistent Memory
	for p in chunk_memory:
		var data = chunk_memory[p]
		if typeof(data) == TYPE_DICTIONARY and data.has("is_boss_room"):
			data["is_boss_room"] = false
func notify_enemy_death(id: String):
	if id == "" or session_killed_enemies.has(id): return
	
	session_killed_enemies.append(id)
	print("WorldManager: Tracked death of ", id, " (Total: ", session_killed_enemies.size(), ")")
	
	# If we just hit the goal, trigger a world recalculation immediately
	# only if no boss is already tracked
	if session_killed_enemies.size() >= BOSS_GOAL_KILLS:
		if not is_boss_room_tracked():
			print("WorldManager: Kill goal met! Force-refreshing world for Boss Designation...")
			_recalculate_active_chunks()

func _get_boss_spawn_reason() -> String:
	# Simple flag check - no complex memory scanning needed
	if is_boss_spawned: 
		return ""
		
	var kill_count = session_killed_enemies.size()
	var room_count = session_visited_rooms.size()
	
	if kill_count >= BOSS_GOAL_KILLS:
		return "KILL GOAL MET (%d/%d)" % [kill_count, BOSS_GOAL_KILLS]
	if room_count >= BOSS_GOAL_ROOMS:
		return "EXPLORATION GOAL MET (%d/%d)" % [room_count, BOSS_GOAL_ROOMS]
		
	return ""

func _on_spawn_text(pos: Vector2, val: String, color: Color, is_crit: bool):
	if not fct_scene or not world_root: return
	var text_node = fct_scene.instantiate()
	world_root.add_child(text_node)
	text_node.setup(pos, val, color, is_crit)

func _on_spawn_blood(pos: Vector2, damage: int):
	if not world_root: return
	
	# Initial setup of blood_root if not exists
	if not blood_root:
		blood_root = Node2D.new()
		blood_root.name = "BloodRoot"
		blood_root.z_index = 1 # Above floor (0), below entities (10+)
		world_root.add_child(blood_root)
		# Ensure blood is below entities but above floor? 
		# Z-index is handled in the stain scene (-5)
	
	# 1. Spawn Splash (Temporary Particle)
	# Scale particle count by damage (Min 4, Max 20)
	var particle_count = clamp(int(damage / 5.0), 4, 30)
	var splash = blood_splash_scene.instantiate()
	world_root.add_child(splash)
	splash.global_position = pos
	splash.amount = particle_count
	
	# 2. Spawn Stain (Persistent Decal)
	# Scale stain quantity by damage (1-3)
	var stain_count = clamp(int(damage / 25.0), 1, 4)
	for i in range(stain_count):
		var stain = blood_stain_scene.instantiate()
		blood_root.add_child(stain)
		stain.global_position = pos + Vector2(randf_range(-12, 12), randf_range(-12, 12))
		
		# Set size based on damage
		if stain.has_method("init_with_damage"):
			stain.init_with_damage(damage)
			
		blood_stain_count += 1
	
	# 3. Culling Logic
	if blood_stain_count > MAX_BLOOD_STAINS:
		var children = blood_root.get_children()
		var to_remove = blood_stain_count - MAX_BLOOD_STAINS
		for i in range(min(to_remove, children.size())):
			children[i].queue_free()
			blood_stain_count -= 1
