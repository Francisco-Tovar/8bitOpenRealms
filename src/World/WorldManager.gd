extends Node

var chunk_size: float = 256.0
var active_chunks: Dictionary = {}
var chunk_memory: Dictionary = {}
var session_killed_enemies: Array = [] # Global kill list for session persistence
var session_visited_rooms: Array[Vector2i] = [] # Rooms actually entered by player

var chunk_scene: PackedScene = preload("res://src/World/WorldChunk.tscn")
var world_root: Node = null
var enabled: bool = true
const BIOMES := {
	DungeonLayout.Place.DUNGEON: preload("res://src/World/Biomes/DungeonBiome.tres"),
	DungeonLayout.Place.FIELDS: preload("res://src/World/Biomes/FieldsBiome.tres"),
	DungeonLayout.Place.TOWN: preload("res://src/World/Biomes/TownBiome.tres"),
}
var current_biome: Biome = BIOMES[DungeonLayout.Place.DUNGEON] # Where the hero is right now

## The run in progress: seed, what changed in the world, and the hero. Gone when he dies, leaves or gives up.
const RUN_PATH := "user://run.dat"
var run_path := RUN_PATH # TestHeroes puts its own here
const RUN_VERSION := 3 # 2: towns were added to the map
var _resume: Dictionary = {} # The run being continued, until the hero stands in it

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

# A run: explore, find the lair, slay its boss. Only then does the way home open, and each further
# lair holds more embers. Embers count once they reach the camp.
const LAIR_ROOMS_FIRST := 6 # Rooms to enter before the first lair is found
const LAIR_ROOMS_NEXT := 8  # ... and after every slain boss
const LAIR_DISTANCE := 6    # At least this many rooms away, beyond everything already loaded
const EMBERS_ELITE := 1
const EMBERS_BOSS := 5      # Times one more than the bosses slain, so 10, 15, 20 ...

# --- ASYNC CHUNK STREAMING ---
const CHUNKS_PER_FRAME = 2          # Max chunks to load per _process frame
const ACTIVE_RADIUS = 2             # 5x5 required grid (radius 2)
const UNLOAD_RADIUS = 4             # Unload beyond this distance
var _load_queue: Array[Vector2i] = []       # Chunks waiting to be loaded
var _refresh_pending: bool = false          # Announce the new map once the queue drains


const BOSS_AREA_MAP = {
	Vector2i(0, 0): "TL", Vector2i(1, 0): "TR",
	Vector2i(0, 1): "BL", Vector2i(1, 1): "BR"
}
var world_seed: int = 0
var layout: DungeonLayout = DungeonLayout.new()
var is_elite_spawned: bool = false
var defeated_elites_count: int = 0
var boss_arena_planned: bool = false
var bosses_slain: int = 0
var lair: Vector2i = Vector2i.ZERO # Top left room of the lair, while boss_arena_planned
var rooms_at_last_boss: int = 0
var lost_embers: int = 0 # For the death screen
var saved_embers: int = 0
var embers: int = 0 # Carried by the hero; lost if he dies


func _ready():
	randomize()
	world_seed = randi()
	layout = DungeonLayout.new(world_seed)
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
		if _refresh_pending:
			_refresh_pending = false
			if StatBus:
				StatBus.map_updated.emit(active_chunks)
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
		_enter_place(biome_at(current_grid_pos))
		var is_new := not session_visited_rooms.has(current_grid_pos)
		if not session_visited_rooms.has(current_grid_pos):
			session_visited_rooms.append(current_grid_pos)
			print("WorldManager: Room Discovered: ", current_grid_pos, " | Total Visited: ", session_visited_rooms.size())
			if not boss_arena_planned:
				_check_boss_arena_spawn()
		_recalculate_active_chunks()
		if is_new:
			save_run()

func biome_at(chunk: Vector2i) -> Biome:
	return BIOMES[layout.place_of(chunk)]

func _enter_place(biome: Biome) -> void:
	var sky := world_root.get_node_or_null("CanvasModulate") as CanvasModulate
	if biome == current_biome:
		if sky and not first_spawn_done:
			sky.color = biome.ambient
		return
	current_biome = biome
	if sky:
		create_tween().tween_property(sky, "color", biome.ambient, 1.5 if first_spawn_done else 0.01)
	var hero := get_tree().get_first_node_in_group("player") as Node2D
	if hero and first_spawn_done:
		StatBus.spawn_text.emit(hero.global_position, "You enter the " + biome.display_name, Color(0.95, 0.88, 0.6), true)

# --- The run in progress -------------------------------------------------------------

func save_run() -> void:
	var hero := get_tree().get_first_node_in_group("player") as PlayerBase
	if not enabled or not first_spawn_done or not _resume.is_empty() or not is_instance_valid(world_root) or hero == null or hero.is_dead:
		return
	var rooms := chunk_memory.duplicate(true)
	for pos: Vector2i in active_chunks:
		rooms[pos] = active_chunks[pos].get_state().duplicate(true)
	for pos: Vector2i in rooms:
		rooms[pos].erase("enemies_spawned") # The living ones come back, the dead ones are listed
	var file := FileAccess.open(run_path, FileAccess.WRITE)
	if file == null:
		push_warning("WorldManager: the run could not be saved.")
		return
	file.store_var({
		"version": RUN_VERSION, "seed": world_seed, "rooms": rooms, "arenas": layout.arenas,
		"visited": session_visited_rooms, "killed": session_killed_enemies, "elites": defeated_elites_count,
		"boss_planned": boss_arena_planned, "bosses_slain": bosses_slain, "lair": lair, "rooms_at_last_boss": rooms_at_last_boss,
		"embers": embers, "portal": portal_instance.global_position if is_instance_valid(portal_instance) else null,
		"job": Job.now(), "hero": SaveManager.pack(hero), "position": hero.global_position, "hp": hero.hp, "mp": hero.mp, "risen": hero.powers.risen,
	})

func _read_run() -> Dictionary:
	if not FileAccess.file_exists(run_path):
		return {}
	var file := FileAccess.open(run_path, FileAccess.READ)
	var data: Variant = file.get_var() if file and file.get_length() > 8 else null
	return data if data is Dictionary and data.get("version") == RUN_VERSION else {}

func has_saved_run() -> bool:
	return not _read_run().is_empty()

func delete_run() -> void:
	if FileAccess.file_exists(run_path):
		DirAccess.remove_absolute(run_path)

## Puts the world back as it was. The main scene then takes the hero from resumed_hero().
func load_run() -> bool:
	var run := _read_run()
	if run.is_empty():
		return false
	_reset_session()
	_resume = run
	world_seed = run["seed"]
	layout = DungeonLayout.new(world_seed)
	for pos: Vector2i in run["arenas"]:
		layout.add_arena_chunk(pos, run["arenas"][pos])
	chunk_memory = run["rooms"]
	session_visited_rooms.assign(run["visited"])
	session_killed_enemies.assign(run["killed"])
	defeated_elites_count = run["elites"]
	boss_arena_planned = run["boss_planned"]
	bosses_slain = run["bosses_slain"]
	lair = run["lair"]
	rooms_at_last_boss = run["rooms_at_last_boss"]
	embers = run["embers"]
	return true

func resumed_run() -> Dictionary:
	return _resume

## The hero stands in the world again.
func finish_resume() -> void:
	var way_home: Variant = _resume["portal"]
	_resume = {}
	if way_home is Vector2:
		_open_portal(way_home)
	StatBus.embers_changed.emit(embers)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		save_run()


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
		first_spawn_done = true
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
	chunk.biome = biome_at(pos)
	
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
	
	# SAFE SPAWN: If this is the start chunk (0,0), find a valid floor for player
	if pos == Vector2i.ZERO and not first_spawn_done and _resume.is_empty():
		_teleport_player_to_safe_zone(chunk)

## Redraws a chunk and its four neighbours after its doors changed.
func rebuild_around(pos: Vector2i) -> void:
	for dir: Vector2i in [Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if active_chunks.has(pos + dir):
			active_chunks[pos + dir].rebuild()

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
			_refresh_pending = false
			if AudioManager:
				AudioManager.play_music(current_biome.music if current_biome else "dungeon")
	else:
		world_root = null
		if enabled and not silent:
			# Only warn if we are actually enabled and expect a world to exist
			printerr("WorldManager: WorldRoot not found in current tree. (Expected in 'Main' scene)")



## The way home. There is only ever one; a newer one replaces it.
func _open_portal(at: Vector2) -> void:
	if not is_instance_valid(world_root):
		return
	if is_instance_valid(portal_instance):
		portal_instance.queue_free()
	portal_instance = portal_scene.instantiate()
	portal_instance.position = at
	world_root.add_child(portal_instance)
	portal_spawned = true
	StatBus.map_updated.emit(active_chunks)

func add_embers(amount: int) -> void:
	embers += amount
	StatBus.embers_changed.emit(embers)
	var hero := get_tree().get_first_node_in_group("player") as Node2D
	if hero:
		StatBus.spawn_text.emit(hero.global_position, "+%d ember%s" % [amount, "" if amount == 1 else "s"], SoulTheme.EMBER, true)
	AudioManager.play("ember")

## Rooms still to enter before the next lair is found.
func rooms_to_lair() -> int:
	return maxi(0, (LAIR_ROOMS_FIRST if bosses_slain == 0 else LAIR_ROOMS_NEXT) + rooms_at_last_boss - session_visited_rooms.size())

func lair_center() -> Vector2:
	return Vector2(lair + Vector2i.ONE) * chunk_size

func _on_session_win():
	print("WorldManager: Session Win - Saving progress and returning to Character Select.")
	# Save the character's progress before leaving
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and SaveManager and StatBus:
		players[0].talents.award_first("escape")
		SaveManager.save_character(StatBus.selected_character, players[0])
		# Extraction is done: nothing later in this frame may kill the saved player.
		players[0].iframe_timer = 1.0
	Camp.bring_home(embers)
	embers = 0
	# The portal emits session_win from a physics callback, where removing the scene is not allowed.
	_return_to_lobby.call_deferred()

func _return_to_lobby():
	clear_session_state()
	get_tree().change_scene_to_file("res://src/UI/CharacterSelect.tscn")

## He falls, and what he carried goes out, but for what the jar saves.
func _on_session_fail_embers() -> void:
	Camp.bring_home(Camp.kept_after_death(embers))
	embers = 0

func _on_session_fail():
	lost_embers = embers - Camp.kept_after_death(embers)
	saved_embers = embers - lost_embers
	_on_session_fail_embers()
	print("WorldManager: Session Fail - Clearing character save immediately and transitioning to Death Summary.")
	if SaveManager and StatBus:
		SaveManager.clear_character(Job.now())
	delete_run()
	if AudioManager:
		AudioManager.stop_music()
		AudioManager.play("death")
	# No limpiamos el estado de sesión inmediatamente para que la pantalla de muerte pueda leer las stats
	get_tree().change_scene_to_file("res://src/UI/DeathScreen.tscn")

## Ends the run for good and gets a new world ready.
func clear_session_state():
	delete_run()
	_reset_session()

## Back to the menu while the saved run stays.
func leave_world() -> void:
	_reset_session()

func _reset_session() -> void:
	_resume = {}
	current_biome = BIOMES[DungeonLayout.Place.DUNGEON]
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
	bosses_slain = 0
	rooms_at_last_boss = 0
	embers = 0
	_load_queue.clear()
	_refresh_pending = false
	world_seed = randi()
	layout = DungeonLayout.new(world_seed)
	print("WorldManager: Session state reset. NEW Seed: ", world_seed)
	print("WorldManager: Session state cleared (Roguelite Reset).")
	if AudioManager:
		AudioManager.stop_music()

func mark_elite_as_defeated():
	defeated_elites_count += 1
	is_elite_spawned = false
	add_embers(EMBERS_ELITE)

func mark_boss_as_defeated():
	bosses_slain += 1
	rooms_at_last_boss = session_visited_rooms.size()
	add_embers(EMBERS_BOSS * (bosses_slain + 1))
	if boss_arena_planned:
		_open_portal(lair_center())
	else: # A boss called up from the debug menu
		_open_portal(Vector2(current_grid_pos) * chunk_size + Vector2(128, 128))
	boss_arena_planned = false
	StatBus.spawn_text.emit(portal_instance.position, "The way home is open", Color(0.5, 0.9, 1.0), true)
	AudioManager.play_music(current_biome.music)
	save_run()

func clear_boss_arena_lockdown(arena_id: String):
	print("WorldManager: CLEARING BOSS ARENA LOCKDOWN for ", arena_id)
	
	for p: Vector2i in active_chunks:
		var chunk = active_chunks[p]
		if chunk.internal_state.get("arena_id") == arena_id:
			chunk.elite_active = false
			chunk.elite_defeated_in_chunk = true
			chunk.can_despawn = true
			layout.sealed.erase(p)
	for p: Vector2i in active_chunks:
		if active_chunks[p].internal_state.get("arena_id") == arena_id:
			rebuild_around(p)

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
	boss_arena_planned = true
	lair = center_coords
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
		layout.add_arena_chunk(target_pos, sub_type)
		print("WorldManager: Boss Arena chunk planned at ", target_pos, " as ", sub_type)

func trigger_megastructure_lockdown(arena_id: String):
	print("WorldManager: MEGASTRUCTURE LOCKDOWN TRIGGERED for ", arena_id)
	for p in active_chunks:
		var chunk = active_chunks[p]
		if chunk.internal_state.get("arena_id") == arena_id:
			chunk.trigger_lockdown(false) # Disable propagation to avoid infinite loops

func _check_boss_arena_spawn():
	if boss_arena_planned: return

	if rooms_to_lair() > 0:
		return
	# Somewhere further out than here, so every lair draws him deeper into the world
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, "lair", bosses_slain])
	for attempt in 300:
		var spread := 0.9 if attempt < 100 else PI
		var way := Vector2(current_grid_pos).angle() + rng.randf_range(-spread, spread)
		var spot := current_grid_pos + Vector2i((Vector2.from_angle(way) * rng.randf_range(LAIR_DISTANCE, LAIR_DISTANCE + 3)).round())
		if not BOSS_AREA_MAP.keys().all(func(o: Vector2i) -> bool: return _is_untouched(spot + o)):
			continue
		plan_boss_arena(spot)
		var hero := get_tree().get_first_node_in_group("player") as Node2D
		if hero:
			StatBus.spawn_text.emit(hero.global_position, "You sense a lair. Its boss guards the way home", SoulTheme.EMBER, true)
			AudioManager.play("roar", -12.0)
		return

## Never loaded in this run, and out of sight of every room that is.
func _is_untouched(chunk: Vector2i) -> bool:
	var away := (chunk - current_grid_pos).abs()
	return maxi(away.x, away.y) >= UNLOAD_RADIUS + 1 and not chunk_memory.has(chunk) and not active_chunks.has(chunk) and not layout.arenas.has(chunk)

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
	#print("WorldManager: Tracked death of ", id, " (Total: ", session_killed_enemies.size(), ")")
	
	#if session_killed_enemies.size() >= ELITE_GOAL_KILLS:
		#if not is_elite_room_tracked():
			#print("WorldManager: Kill goal met! Force-refreshing world for Elite Designation...")
			#_recalculate_active_chunks()


static func is_number_text(val: String) -> bool:
	return val.trim_prefix("+").trim_suffix("!").is_valid_int()

func _on_spawn_text(pos: Vector2, val: String, color: Color, is_crit: bool):
	# Only numbers are drawn in the world; SoulHUD shows the words
	if not fct_scene or not is_instance_valid(world_root) or not is_number_text(val): return
	var text_node = fct_scene.instantiate()
	text_node.z_index = 50
	world_root.add_child(text_node)
	text_node.setup(pos, val, color, is_crit)

func _on_spawn_blood(pos: Vector2, damage: int):
	if not is_instance_valid(world_root): return
	
	if not is_instance_valid(blood_root):
		blood_root = Node2D.new()
		blood_root.name = "BloodRoot"
		blood_root.z_index = 1 # The stains themselves lie on the ground
		world_root.add_child(blood_root)
		blood_stain_count = 0
	
	var particle_count = clamp(int(damage / 5.0), 4, 30)
	var splash = blood_splash_scene.instantiate()
	world_root.add_child(splash)
	splash.global_position = pos
	splash.amount = particle_count
	
	var stain_count = clamp(int(damage / 60.0), 1, 2)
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
