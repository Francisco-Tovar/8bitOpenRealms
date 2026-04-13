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
var boss_spawned_this_session: bool = false
var portal_instance: Node = null # Persistent instance
var portal_scene = preload("res://src/World/ExtractionPortal.tscn")

const BOSS_GOAL_KILLS = 10
const BOSS_GOAL_ROOMS = 10
const EXTRACTION_DISTANCE = 40.0

func _ready():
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
	
	# Initial position sync
	var p = get_tree().get_nodes_in_group("player").front()
	if p:
		update_grid(p.global_position)

func update_grid(player_pos: Vector2) -> void:
	# Garbage collect bugged portal
	if portal_spawned and is_instance_valid(portal_instance):
		if portal_instance.global_position.x < -1000000:
			portal_instance.queue_free()
			portal_instance = null
			portal_spawned = false

	var new_grid_pos = Vector2i(floor(player_pos.x / chunk_size), floor(player_pos.y / chunk_size))
	
	if new_grid_pos != current_grid_pos:
		current_grid_pos = new_grid_pos
		if not session_visited_rooms.has(current_grid_pos):
			session_visited_rooms.append(current_grid_pos)
			print("WorldManager: Room Discovered: ", current_grid_pos, " | Total Visited: ", session_visited_rooms.size())
		_recalculate_active_chunks()
		_check_extraction_eligibility()

func _recalculate_active_chunks() -> void:
	# Check if world_root is still valid and inside tree
	if not is_instance_valid(world_root) or not world_root.is_inside_tree():
		world_root = null
		active_chunks.clear() # Scene changed, all old chunks are gone
		current_grid_pos = Vector2i(-9999, -9999) # Force re-eval
		first_spawn_done = false
		_find_world_root()
		if not world_root: return
		
	var required_chunks = []
	
	# 3x3 required chunks
	for x in range(-1, 2):
		for y in range(-1, 2):
			required_chunks.append(current_grid_pos + Vector2i(x, y))
			
	# Unload chunks that are not in the 3x3
	var chunks_to_remove = []
	for pos in active_chunks.keys():
		if not required_chunks.has(pos):
			var chunk_node = active_chunks[pos]
			
			# PERSISTENCE: Save state before destruction
			chunk_memory[pos] = chunk_node.get_state()
			
			chunk_node.queue_free()
			chunks_to_remove.append(pos)
			
	for pos in chunks_to_remove:
		active_chunks.erase(pos)
		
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
			
			# Case B: New designation (Only if not already spawned in this session/loop)
			var spawn_reason = _get_boss_spawn_reason()
			if not was_boss_room and spawn_reason != "" and not boss_spawned_this_session and not chunk_memory.has("boss_encountered") and not _is_boss_room_tracked():
				_clear_all_boss_designations() # ENSURE SINGULARITY
				chunk.is_boss_room = true
				boss_spawned_this_session = true
				print("WorldManager: BOSS ARENA DESIGNATED! Reason: ", spawn_reason, " | Pos: ", pos)
			
			world_root.add_child(chunk)
			
			# Initialize AFTER adding to the tree so get_parent() is valid for spawned entities
			chunk.initialize(pos)
			active_chunks[pos] = chunk
			
			# PERSISTENCE: Apply state if it exists
			if chunk_memory.has(pos):
				chunk.set_state(chunk_memory[pos])
			
			# SAFE SPAWN: If this is the start chunk (0,0), find a valid floor for player
			if pos == Vector2i.ZERO and not first_spawn_done:
				first_spawn_done = true
				_teleport_player_to_safe_zone(chunk)
				
	if StatBus:
		StatBus.map_updated.emit(active_chunks)

func _teleport_player_to_safe_zone(chunk: WorldChunk):
	var player = get_tree().get_nodes_in_group("player").front()
	if player:
		player.global_position = chunk.get_first_floor_pos()
		print("WorldManager: Player spawned safely at ", player.global_position)
	else:
		print("WorldManager: ERROR - Player not found in 'player' group!")

func _find_world_root():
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
		print("WorldManager: Found WorldRoot at ", world_root.get_path())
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
	boss_spawned_this_session = false
	print("WorldManager: Session state cleared (Roguelite Reset).")

func mark_boss_as_defeated():
	chunk_memory["boss_encountered"] = true
	print("WorldManager: Boss officially defeated - Progression saved.")

func _is_boss_room_tracked() -> bool:
	# Check Active Chunks nearby
	for p in active_chunks:
		if active_chunks[p].is_boss_room: return true
		
	# Check Persistent Memory but only if it's reasonably close (< 10 chunks)
	var player = get_tree().get_nodes_in_group("player").front()
	if player:
		var p_grid = Vector2i(floor(player.global_position.x / 256.0), floor(player.global_position.y / 256.0))
		for p in chunk_memory:
			var data = chunk_memory[p]
			if typeof(data) == TYPE_DICTIONARY and data.get("is_boss_room", false):
				var dist_to_boss = (p - p_grid).length()
				if dist_to_boss < 10.0:
					return true
				else:
					# Player is too far, allow a new boss designation closer to current path
					# We don't remove the old one from memory yet, but we allow Case B to trigger again
					pass
			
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
func _get_boss_spawn_reason() -> String:
	var kill_count = session_killed_enemies.size()
	var room_count = session_visited_rooms.size()
	
	if kill_count >= BOSS_GOAL_KILLS:
		return "KILL GOAL MET (%d/10)" % kill_count
	if room_count >= BOSS_GOAL_ROOMS:
		return "EXPLORATION GOAL MET (%d/10)" % room_count
		
	return ""
