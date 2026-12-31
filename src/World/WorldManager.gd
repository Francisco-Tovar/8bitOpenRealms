extends Node

var chunk_size: float = 256.0
var active_chunks: Dictionary = {}
var chunk_memory: Dictionary = {}
var session_killed_enemies: Array = [] # Global kill list for session persistence
var session_visited_rooms: Array[Vector2i] = [] # Rooms actually entered by player

var chunk_scene: PackedScene = preload("res://src/World/WorldChunk.tscn")
var world_root: Node = null
var enabled: bool = true
var current_biome: Biome = preload("res://src/World/Biomes/DungeonBiome.tres")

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

const ELITE_GOAL_KILLS = 5
const ELITE_GOAL_ROOMS = 5

# Extraction & Boss spawn thresholds
const EXTRACTION_MIN_ELITES: int = 1   # Defeat 1 elite OR satisfy kills + rooms below
const EXTRACTION_MIN_KILLS: int = 8
const EXTRACTION_MIN_ROOMS: int = 8
const BOSS_MIN_LEVEL: int = 8      # Player must be at least this level
const BOSS_MIN_ROOMS: int = 40     # Player must have explored this many rooms

# --- ASYNC CHUNK STREAMING ---
const CHUNKS_PER_FRAME = 2          # Max chunks to load per _process frame
const ACTIVE_RADIUS = 2             # 5x5 required grid (radius 2)
const UNLOAD_RADIUS = 4             # Unload beyond this distance
var _load_queue: Array[Vector2i] = []       # Chunks waiting to be loaded
var _refresh_pending: bool = false          # Flag to batch refresh after queue drains
var _newly_loaded_batch: Array[Vector2i] = [] # Track loaded chunks for refresh pass


const BOSS_AREA_MAP = {
	Vector2i(0, 0): "TL", Vector2i(1, 0): "TR",
	Vector2i(0, 1): "BL", Vector2i(1, 1): "BR"
}
var world_seed: int = 0
var is_elite_spawned: bool = false
var defeated_elites_count: int = 0
var boss_arena_planned: bool = false
var boss_defeated: bool = false


func _ready():
	randomize()
	world_seed = randi()
	print("WorldManager: Session started with Seed: ", world_seed)
	# Set Custom Mouse Cursor (2.0x size)
	var cursor_tex = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0060.png")
	var cursor_img = cursor_tex.get_image()
	cursor_img.resize(32, 32, Image.INTERPOLATE_NEAREST)
	
	# Adjust opacity to 75%
	for x in range(cursor_img.get_width()):
		for y in range(cursor_img.get_height()):
			var color = cursor_img.get_pixel(x, y)
			color.a *= 0.75
			cursor_img.set_pixel(x, y, color)
			
	var cursor_final = ImageTexture.create_from_image(cursor_img)
	Input.set_custom_mouse_cursor(cursor_final, Input.CURSOR_ARROW, Vector2(16, 16))
	
	# Wait for first update_grid or manual registration
	# No longer searching in _ready() to avoid "CRITICAL" false positives in menus
	
	if StatBus:
		StatBus.session_win.connect(_on_session_win)
		StatBus.session_fail.connect(_on_session_fail)
		StatBus.spawn_text.connect(_on_spawn_text)
		StatBus.spawn_blood.connect(_on_spawn_blood)
	
	# Initial position sync
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		update_grid(players[0].global_position)

func _process(_delta):
	# --- ASYNC CHUNK LOADER ---
	if _load_queue.is_empty():
		# Queue drained — run batched neighbor refresh if pending
		if _refresh_pending and _newly_loaded_batch.size() > 0:
			_batch_refresh_neighbors()
			_refresh_pending = false
		return
	
	if not is_instance_valid(world_root): return
	
	var loaded_this_frame = 0
	while not _load_queue.is_empty() and loaded_this_frame < CHUNKS_PER_FRAME:
		var pos = _load_queue.pop_front()
		
		# Skip if already loaded (could happen if queued twice)
		if active_chunks.has(pos):
			continue
		
		_load_single_chunk(pos)
		loaded_this_frame += 1

func update_grid(player_pos: Vector2) -> void:
	# Garbage collect bugged portal
	if portal_spawned and is_instance_valid(portal_instance):
		if portal_instance.global_position.x < -1000000:
			portal_instance.queue_free()
			portal_instance = null
			portal_spawned = false

	if not enabled: return

	var new_grid_pos = Vector2i(floor(player_pos.x / chunk_size), floor(player_pos.y / chunk_size))
	
	if new_grid_pos != current_grid_pos or active_chunks.is_empty():
		_find_world_root() 
		if not is_instance_valid(world_root): return # Wait for world root to be ready before updating pos
		
		current_grid_pos = new_grid_pos
		if not session_visited_rooms.has(current_grid_pos):
			session_visited_rooms.append(current_grid_pos)
			print("WorldManager: Room Discovered: ", current_grid_pos, " | Total Visited: ", session_visited_rooms.size())
			# Check extraction & boss conditions every time a new room is found
			_check_extraction_spawn()
			if not boss_arena_planned:
				_check_boss_arena_spawn()
		_recalculate_active_chunks()


func _recalculate_active_chunks() -> void:
	if not is_instance_valid(world_root):
		return
	
	# Build required set (5x5 active)
	var required_chunks: Array[Vector2i] = []
	for x in range(-ACTIVE_RADIUS, ACTIVE_RADIUS + 1):
		for y in range(-ACTIVE_RADIUS, ACTIVE_RADIUS + 1):
			required_chunks.append(current_grid_pos + Vector2i(x, y))
	
	# Unload chunks beyond UNLOAD_RADIUS
	var chunks_to_remove = []
	for pos in active_chunks.keys():
		var chunk_node = active_chunks[pos]
		var dist = max(abs(pos.x - current_grid_pos.x), abs(pos.y - current_grid_pos.y))
		
		# PERSISTENCE EXEMPTION: Never unload chunks that are ELITE arenas
		if dist > UNLOAD_RADIUS and chunk_node.can_despawn and not chunk_node.is_elite_room:
			# PERSISTENCE: Save state before destruction
			chunk_memory[pos] = chunk_node.get_state()
			chunk_node.queue_free()
			chunks_to_remove.append(pos)
		elif not chunk_node.can_despawn or chunk_node.is_elite_room:
			# Keep it in active_chunks regardless of distance
			pass
			
	for pos in chunks_to_remove:
		active_chunks.erase(pos)
	
	# FIRST SPAWN: Load spawn chunk + immediate neighbors synchronously
	if not first_spawn_done:
		for pos in required_chunks:
			if not active_chunks.has(pos):
				_load_single_chunk(pos)
		_batch_refresh_neighbors()
		
		if StatBus:
			StatBus.map_updated.emit(active_chunks)
		return
	
	# ASYNC: Queue chunks that need loading (sorted by distance to player for priority)
	var to_queue: Array[Vector2i] = []
	for pos in required_chunks:
		if not active_chunks.has(pos) and not _load_queue.has(pos):
			to_queue.append(pos)
	
	# Sort by distance to player (closest first)
	to_queue.sort_custom(func(a, b):
		var da = abs(a.x - current_grid_pos.x) + abs(a.y - current_grid_pos.y)
		var db = abs(b.x - current_grid_pos.x) + abs(b.y - current_grid_pos.y)
		return da < db
	)
	
	_load_queue.append_array(to_queue)
	
	if to_queue.size() > 0:
		_refresh_pending = true
	
	if StatBus:
		StatBus.map_updated.emit(active_chunks)

func _load_single_chunk(pos: Vector2i) -> void:
	var chunk = chunk_scene.instantiate()
	chunk.biome = current_biome
	
	# Determine if it's an elite room
	var was_existing_elite = false
	if chunk_memory.has(pos):
		was_existing_elite = chunk_memory[pos].get("is_elite_room", false)
	
	if was_existing_elite:
		chunk.is_elite_room = true
		if not chunk_memory.has(pos):
			chunk_memory[pos] = {}
		chunk_memory[pos]["is_elite_room"] = true
		chunk_memory[pos]["elite_defeated_in_chunk"] = false
		print("WorldManager: ELITE ARENA DESIGNATED! (Legacy Support) | Pos: ", pos)
	
	world_root.add_child(chunk)
	active_chunks[pos] = chunk
	
	# PERSISTENCE: Apply state BEFORE initialization
	if chunk_memory.has(pos):
		chunk.set_state(chunk_memory[pos])
		
	chunk.initialize(pos)
	_newly_loaded_batch.append(pos)
	
	# SAFE SPAWN: If this is the start chunk (0,0), find a valid floor for player
	if pos == Vector2i.ZERO and not first_spawn_done:
		first_spawn_done = true
		_teleport_player_to_safe_zone(chunk)

func _batch_refresh_neighbors() -> void:
	if _newly_loaded_batch.is_empty(): return
	
	var needs_refresh: Dictionary = {} # pos -> true (used as a set)
	for pos in _newly_loaded_batch:
		for dir in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n_pos = pos + dir
			# Only refresh chunks that already existed (not newly loaded ones)
			if active_chunks.has(n_pos) and not _newly_loaded_batch.has(n_pos):
				needs_refresh[n_pos] = true
	
	for n_pos in needs_refresh.keys():
		if active_chunks.has(n_pos):
			var n_chunk = active_chunks[n_pos]
			n_chunk._generate_from_pattern()
			n_chunk._generate_collisions()
	
	_newly_loaded_batch.clear()
	
	if StatBus:
		StatBus.map_updated.emit(active_chunks)

func _refresh_neighbor_tiling(pos: Vector2i) -> void:
	# Tell adjacent chunks to redraw their tiling because a new neighbor just appeared
	for dir in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var n_pos = pos + dir
		if active_chunks.has(n_pos):
			var n_chunk = active_chunks[n_pos]
			if n_chunk.has_method("_generate_from_pattern"):
				n_chunk._generate_from_pattern() # Redraw tiles with neighbor awareness
				n_chunk._generate_collisions()   # Update collisions too just in case

func _teleport_player_to_safe_zone(chunk: WorldChunk):
	var player = get_tree().get_nodes_in_group("player").front()
	if player:
		player.global_position = chunk.get_first_floor_pos()
		print("WorldManager: Player spawned safely at ", player.global_position)
	else:
		print("WorldManager: ERROR - Player not found in 'player' group!")

func _find_world_root(silent: bool = false):
	var old_root = world_root if is_instance_valid(world_root) else null
	world_root = null
	
	# Priority 1: Check if the current scene IS the main game scene
	if get_tree().current_scene and get_tree().current_scene.name == "Main":
		world_root = get_tree().current_scene.get_node_or_null("GameLayer/TubeContainer/GameViewport/WorldRoot")
	
	# Priority 2: Recursive search (fallback)
	if not is_instance_valid(world_root):
		world_root = get_tree().get_root().find_child("WorldRoot", true, false)
	
	# Priority 3: Hardcoded path (legacy fallback)
	if not is_instance_valid(world_root):
		world_root = get_node_or_null("/root/Main/GameLayer/TubeContainer/GameViewport/WorldRoot")
		
	if is_instance_valid(world_root):
		if world_root != old_root:
			print("WorldManager: Found NEW WorldRoot at ", world_root.get_path(), ". Resetting world state.")
			active_chunks.clear()
			first_spawn_done = false
			blood_root = null
			blood_stain_count = 0
			_load_queue.clear()
			_newly_loaded_batch.clear()
			_refresh_pending = false
			if AudioManager:
				AudioManager.play_music()
	else:
		world_root = null
		if enabled and not silent:
			# Only warn if we are actually enabled and expect a world to exist
			printerr("WorldManager: WorldRoot not found in current tree. (Expected in 'Main' scene)")



func _spawn_extraction_portal(override_grid_pos: Variant = null):
	if not portal_scene or not is_instance_valid(world_root): return
	
	if is_instance_valid(portal_instance) or portal_spawned:
		return

	var grid_target: Vector2i = current_grid_pos
	if override_grid_pos is Vector2i:
		grid_target = override_grid_pos

	var target_pos = Vector2(grid_target.x * 256.0 + 128.0, grid_target.y * 256.0 + 128.0)
	if active_chunks.has(grid_target):
		target_pos = active_chunks[grid_target].get_first_floor_pos()

	var portal = portal_scene.instantiate()
	portal_instance = portal
	portal.global_position = target_pos
	world_root.add_child(portal)
	portal_spawned = true
	print("WorldManager: EXTRACTION PORTAL INITIALIZED at ", target_pos)
	
	var players = get_tree().get_nodes_in_group("player")
	if StatBus and players.size() > 0:
		StatBus.spawn_text.emit(players[0].global_position, "EXTRACTION SIGNAL ACTIVE!", Color.CYAN, true)
	if StatBus:
		StatBus.map_updated.emit(active_chunks)

func _check_extraction_spawn():
	if portal_spawned: return
	var enough_elites = defeated_elites_count >= EXTRACTION_MIN_ELITES
	var enough_exploration = (
		session_killed_enemies.size() >= EXTRACTION_MIN_KILLS
		and session_visited_rooms.size() >= EXTRACTION_MIN_ROOMS
	)
	if enough_elites or enough_exploration:
		# Spawn portal in a safe neighboring or origin-ward visited room if possible so player doesn't instantly step on it mid-fight
		var spawn_room = current_grid_pos
		for i in range(session_visited_rooms.size() - 1, -1, -1):
			var candidate = session_visited_rooms[i]
			if candidate != current_grid_pos and active_chunks.has(candidate):
				spawn_room = candidate
				break
		_spawn_extraction_portal(spawn_room)

func _on_session_win():
	print("WorldManager: Session Win - Saving progress and returning to Character Select.")
	# Save the character's progress before leaving
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and SaveManager and StatBus:
		SaveManager.save_character(StatBus.selected_character, players[0])
		# Extraction is done: nothing later in this frame may kill the saved player.
		players[0].iframe_timer = 1.0
	# The portal emits session_win from a physics callback, where removing the scene is not allowed.
	_return_to_lobby.call_deferred()

func _return_to_lobby():
	clear_session_state()
	get_tree().change_scene_to_file("res://src/UI/CharacterSelect.tscn")

func _on_session_fail():
	print("WorldManager: Session Fail - Clearing character save immediately and transitioning to Death Summary.")
	if SaveManager and StatBus:
		var char_name = StatBus.selected_character if StatBus.selected_character != "" else "Knight"
		SaveManager.clear_character(char_name)
	if AudioManager:
		AudioManager.stop_music()
	# No limpiamos el estado de sesión inmediatamente para que la pantalla de muerte pueda leer las stats
	get_tree().change_scene_to_file("res://src/UI/DeathScreen.tscn")

func clear_session_state():
	chunk_memory.clear()
	active_chunks.clear()
	session_killed_enemies.clear()
	session_visited_rooms.clear()
	first_spawn_done = false
	current_grid_pos = Vector2i(-9999, -9999)
	portal_spawned = false
	portal_instance = null
	world_root = null
	blood_root = null
	blood_stain_count = 0
	is_elite_spawned = false
	defeated_elites_count = 0
	boss_arena_planned = false
	boss_defeated = false
	_load_queue.clear()
	_newly_loaded_batch.clear()
	_refresh_pending = false
	world_seed = randi()
	print("WorldManager: Session state reset. NEW Seed: ", world_seed)
	print("WorldManager: Session state cleared (Roguelite Reset).")
	if AudioManager:
		AudioManager.stop_music()

func mark_elite_as_defeated():
	defeated_elites_count += 1
	is_elite_spawned = false
	print("WorldManager: Elite derrotado. Total: ", defeated_elites_count)
	_check_extraction_spawn()

func mark_boss_as_defeated():
	boss_defeated = true
	print("WorldManager: BOSS DEFEATED! Victory sequence initiated.")
	# Maybe drop a special item or trigger extraction portal directly?
	_spawn_extraction_portal()
	
	if StatBus:
		StatBus.spawn_text.emit(current_grid_pos * chunk_size + Vector2(128, 128), "VICTORY!", Color.GOLD, true)

func clear_boss_arena_lockdown(arena_id: String):
	print("WorldManager: CLEARING BOSS ARENA LOCKDOWN for ", arena_id)
	
	var affected_chunks = []
	
	for p in active_chunks:
		var chunk = active_chunks[p]
		if chunk.internal_state.get("arena_id") == arena_id:
			chunk.elite_active = false
			chunk.elite_defeated_in_chunk = true
			chunk.can_despawn = true
			affected_chunks.append(chunk)
			
			for dir in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
				if active_chunks.has(p + dir):
					var n = active_chunks[p + dir]
					if not n.internal_state.get("is_boss_arena", false) and not affected_chunks.has(n):
						affected_chunks.append(n)
						
	# Pass 1: Reset all affected chunks to base patterns WITHOUT neighbor sealing
	for c in affected_chunks:
		c.ignore_neighbor_seals = true
		c._generate_from_pattern()
		c.ignore_neighbor_seals = false
		
	# Pass 2: Re-evaluate neighbor seals and collisions (now that everyone is open)
	for c in affected_chunks:
		c._generate_from_pattern()
		c._generate_collisions()



func is_elite_room_tracked() -> bool:
	# Check Active Chunks: If an elite is ALIVE, we don't spawn another one
	for p in active_chunks:
		var chunk = active_chunks[p]
		if chunk.is_elite_room and not chunk.elite_defeated_in_chunk:
			return true
		
	# 2. Check Persistent Memory: Is there ANY un-defeated elite room anywhere in the world?
	for p in chunk_memory:
		var data = chunk_memory[p]
		if typeof(data) == TYPE_DICTIONARY and data.get("is_elite_room", false):
			if not data.get("elite_defeated_in_chunk", false):
				return true
	
	return false

func plan_boss_arena(center_coords: Vector2i):
	var arena_id = "arena_%d_%d" % [center_coords.x, center_coords.y]
	for offset in BOSS_AREA_MAP.keys():
		var target_pos = center_coords + offset
		var sub_type = BOSS_AREA_MAP[offset]
		
		if not chunk_memory.has(target_pos):
			chunk_memory[target_pos] = {}
		
		chunk_memory[target_pos]["is_boss_arena"] = true
		chunk_memory[target_pos]["sub_type"] = sub_type
		chunk_memory[target_pos]["cleared"] = false
		chunk_memory[target_pos]["arena_id"] = arena_id
		print("WorldManager: Boss Arena chunk planned at ", target_pos, " as ", sub_type)

func trigger_megastructure_lockdown(arena_id: String):
	print("WorldManager: MEGASTRUCTURE LOCKDOWN TRIGGERED for ", arena_id)
	for p in active_chunks:
		var chunk = active_chunks[p]
		if chunk.internal_state.get("arena_id") == arena_id:
			chunk.trigger_lockdown(false) # Disable propagation to avoid infinite loops

func _check_boss_arena_spawn():
	if boss_arena_planned: return

	# Condition: player must have explored enough AND be strong enough
	var rooms_explored = session_visited_rooms.size()
	var players = get_tree().get_nodes_in_group("player")
	var player_level = 1
	if players.size() > 0 and "level" in players[0]:
		player_level = players[0].level

	print("WorldManager: Boss check — Level: %d/%d | Rooms: %d/%d" % [player_level, BOSS_MIN_LEVEL, rooms_explored, BOSS_MIN_ROOMS])

	if player_level < BOSS_MIN_LEVEL or rooms_explored < BOSS_MIN_ROOMS:
		return

	print("WorldManager: BOSS CONDITIONS MET (Lv%d, %d rooms). Planning Boss Arena..." % [player_level, rooms_explored])
	var player_grid_pos = current_grid_pos
	if player_grid_pos == Vector2i(-9999, -9999): player_grid_pos = Vector2i.ZERO
	
	var found_spot = false
	var target_center: Vector2i
	
	# Attempt to find a free spot in 50 attempts
	for attempt in range(50):
		var angle = randf() * TAU
		var dist = randi_range(10, 15)
		var offset_vec = Vector2(cos(angle), sin(angle)) * dist
		target_center = player_grid_pos + Vector2i(round(offset_vec.x), round(offset_vec.y))
		
		# Check if 2x2 is free in chunk_memory
		var is_free = true
		for offset in BOSS_AREA_MAP.keys():
			if chunk_memory.has(target_center + offset):
				is_free = false
				break
		
		if is_free:
			found_spot = true
			break
	
	if found_spot:
		boss_arena_planned = true
		plan_boss_arena(target_center)
		print("WorldManager: BOSS ARENA constructed at ", target_center)
		
		if StatBus:
			if players.size() > 0:
				StatBus.spawn_text.emit(players[0].global_position, "BOSS ANOMALY DETECTED!", Color.GOLD, true)
	else:
		print("WorldManager: FAILED to find free spot for Boss Arena after 50 attempts.")

func _clear_all_elite_designations():
	# 1. Clear Active Chunks
	for p in active_chunks:
		var chunk = active_chunks[p]
		if chunk.is_elite_room:
			chunk.is_elite_room = false
			if chunk.is_in_group("elite_rooms"):
				chunk.remove_from_group("elite_rooms")
				
	# 2. Clear Persistent Memory
	for p in chunk_memory:
		var data = chunk_memory[p]
		if typeof(data) == TYPE_DICTIONARY and data.has("is_elite_room"):
			data["is_elite_room"] = false

func notify_enemy_death(id: String):
	if id == "" or session_killed_enemies.has(id): return	
	session_killed_enemies.append(id)
	_check_extraction_spawn()
	#print("WorldManager: Tracked death of ", id, " (Total: ", session_killed_enemies.size(), ")")
	
	#if session_killed_enemies.size() >= ELITE_GOAL_KILLS:
		#if not is_elite_room_tracked():
			#print("WorldManager: Kill goal met! Force-refreshing world for Elite Designation...")
			#_recalculate_active_chunks()


func _on_spawn_text(pos: Vector2, val: String, color: Color, is_crit: bool):
	if not fct_scene or not is_instance_valid(world_root): return
	var text_node = fct_scene.instantiate()
	world_root.add_child(text_node)
	text_node.setup(pos, val, color, is_crit)

func _on_spawn_blood(pos: Vector2, damage: int):
	if not is_instance_valid(world_root): return
	
	if not is_instance_valid(blood_root):
		blood_root = Node2D.new()
		blood_root.name = "BloodRoot"
		blood_root.z_index = 1
		world_root.add_child(blood_root)
		blood_stain_count = 0
	
	var particle_count = clamp(int(damage / 5.0), 4, 30)
	var splash = blood_splash_scene.instantiate()
	world_root.add_child(splash)
	splash.global_position = pos
	splash.amount = particle_count
	
	var stain_count = clamp(int(damage / 25.0), 1, 4)
	for i in range(stain_count):
		var stain = blood_stain_scene.instantiate()
		blood_root.add_child(stain)
		stain.global_position = pos + Vector2(randf_range(-12, 12), randf_range(-12, 12))
		if stain.has_method("init_with_damage"):
			stain.init_with_damage(damage)
		blood_stain_count += 1
	
	if blood_stain_count > MAX_BLOOD_STAINS:
		var children = blood_root.get_children()
		var to_remove = blood_stain_count - MAX_BLOOD_STAINS
		for i in range(min(to_remove, children.size())):
			children[i].queue_free()
			blood_stain_count -= 1
