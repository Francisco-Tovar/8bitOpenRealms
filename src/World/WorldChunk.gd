extends Node2D
class_name WorldChunk

## GRID CONFIGURATION
const CHUNK_SIZE = 16
const TILE_SIZE = 16

## ATLAS COORDINATES (Verified Stable)
const ATLAS_ROOF = Vector2i(0, 0)  # tile_0000
const ATLAS_FLOOR = Vector2i(0, 4) # tile_0048
const ATLAS_WALL = Vector2i(4, 3)  # tile_0040

## PATTERN DICTIONARY (Final 10 Curated Rooms)
# Static patterns removed in favor of RoomGenerator.gd algorithm

enum TileType { ROOF, FLOOR, WALL, ENTRY }

var grid_pos: Vector2i = Vector2i.ZERO
var map_layer: TileMapLayer
var static_body: StaticBody2D
var enemy_scene = preload("res://src/Enemies/EnemyBase.tscn")
var artifact_scene = preload("res://src/Items/ArtifactItem.tscn")
var elite_spider_scene = preload("res://src/Enemies/EliteSpider.tscn")
var elite_crab_scene = preload("res://src/Enemies/EliteCrab.tscn")

var is_elite_room: bool = false
var can_despawn: bool = true # Elite rooms set this to false
var elite_active: bool = false
var elite_defeated_in_chunk: bool = false

# Logical Buffer
var logical_grid: Array = []
var internal_state: Dictionary = { "opened_chests": [] }

func get_state() -> Dictionary:
	internal_state["is_elite_room"] = is_elite_room
	internal_state["elite_defeated_in_chunk"] = elite_defeated_in_chunk
	return internal_state

func set_state(state: Dictionary) -> void:
	if state.has("opened_chests"):
		internal_state["opened_chests"] = state["opened_chests"]
	if state.has("is_elite_room"):
		is_elite_room = state["is_elite_room"]
	if state.has("elite_defeated_in_chunk"):
		elite_defeated_in_chunk = state["elite_defeated_in_chunk"]
	if state.has("saved_pattern"):
		internal_state["saved_pattern"] = state["saved_pattern"]
		_generate_from_pattern() # Refresh visuals with saved pattern
		_generate_collisions()

func _ready():
	if has_node("GridLineX"): $GridLineX.visible = false
	if has_node("GridLineY"): $GridLineY.visible = false

func _setup_layer():
	if has_node("TileMapLayer"):
		map_layer = $TileMapLayer
	else:
		map_layer = TileMapLayer.new()
		map_layer.name = "TileMapLayer"
		add_child(map_layer)
	
	map_layer.show_behind_parent = true
	map_layer.z_index = -5 # Floor slightly behind player
	map_layer.visible = true

func _setup_physics():
	if has_node("StaticBody2D"):
		static_body = $StaticBody2D
	else:
		static_body = StaticBody2D.new()
		static_body.name = "StaticBody2D"
		static_body.collision_layer = 1
		add_child(static_body)

func initialize(pos: Vector2i) -> void:
	_setup_layer()
	_setup_physics()
	
	grid_pos = pos
	position = Vector2(pos.x * 256.0, pos.y * 256.0)
	
	if is_elite_room:
		add_to_group("elite_rooms")
	
	if WorldManager:
		seed(hash(Vector3(pos.x, pos.y, WorldManager.world_seed)))
	else:
		seed(hash(Vector2(pos.x, pos.y)))
	
	_generate_from_pattern()
	_generate_collisions()
	
	if is_elite_room:
		if not elite_defeated_in_chunk:
			# If we want them to spawn in the center immediately (no ambush)
			_spawn_elite()
	else:
		_spawn_enemies()

func _generate_from_pattern() -> void:
	var ts = map_layer.tile_set
	var source_id = 0
	if ts:
		source_id = ts.get_source_id(0)
		if source_id == -1: source_id = 0
		
	map_layer.clear()
	
	var pattern: Array[String] = []
	
	if internal_state.get("saved_pattern", []).size() > 0:
		pattern = internal_state["saved_pattern"]
	elif is_elite_room:
		# Dynamic Elite Arena (Simple Large Box)
		pattern = [
			"OOOOO#++++#OOOOO", "O#####....#####O", "#..............#", "#..............#",
			"#..............#", "#..............#", "+..............+", "+..............+",
			"+..............+", "+..............+", "#..............#", "#..............#",
			"#..............#", "#..............#", "O#####....#####O", "OOOOO#++++#OOOOO"
		]
		internal_state["saved_pattern"] = pattern
	else:
		# Use Procedural Room Generator
		pattern = RoomGenerator.generate_random_room()
		internal_state["saved_pattern"] = pattern
	
	# Initialize logical grid
	logical_grid.clear()
	for y in range(CHUNK_SIZE):
		logical_grid.append([])
		for x in range(CHUNK_SIZE):
			logical_grid[y].append(TileType.ROOF)
	
	# Parse ASCII and Set Cells Directly
	for y in range(CHUNK_SIZE):
		var row_str = pattern[y]
		for x in range(CHUNK_SIZE):
			var tile_char = row_str[x]
			var cell_pos = Vector2i(x, y)
			var atlas_coords = ATLAS_ROOF
			
			match tile_char:
				".":
					atlas_coords = ATLAS_FLOOR
					logical_grid[y][x] = TileType.FLOOR
				"+":
					atlas_coords = ATLAS_FLOOR
					logical_grid[y][x] = TileType.ENTRY
				"#":
					atlas_coords = ATLAS_WALL
					logical_grid[y][x] = TileType.WALL
				"O":
					atlas_coords = ATLAS_ROOF
					logical_grid[y][x] = TileType.ROOF
			
			# Lockdown: Temporarily turn non-entry '+' into walls if it's an elite room
			if elite_active and tile_char == "+":
				atlas_coords = ATLAS_WALL
				logical_grid[y][x] = TileType.WALL
				
			map_layer.set_cell(cell_pos, source_id, atlas_coords)

func _generate_collisions():
	if not static_body: return
	
	# Clear old collisions (Crucial for lockdown lift)
	for child in static_body.get_children():
		child.queue_free()
		
	for y in range(CHUNK_SIZE):
		var start_x = -1
		for x in range(CHUNK_SIZE):
			var is_solid = (logical_grid[y][x] != TileType.FLOOR and logical_grid[y][x] != TileType.ENTRY)
			if is_solid and start_x == -1:
				start_x = x
			elif not is_solid and start_x != -1:
				_add_collision_rect(start_x, x - 1, y)
				start_x = -1
		if start_x != -1:
			_add_collision_rect(start_x, 15, y)

func _add_collision_rect(x1: int, x2: int, y: int) -> void:
	var width_tiles = (x2 - x1) + 1
	var shape = RectangleShape2D.new()
	shape.size = Vector2(width_tiles * TILE_SIZE, TILE_SIZE)
	var col_node = CollisionShape2D.new()
	col_node.shape = shape
	col_node.position = Vector2(x1 * TILE_SIZE + (width_tiles * TILE_SIZE) / 2.0, y * TILE_SIZE + (TILE_SIZE / 2.0))
	static_body.add_child(col_node)

func get_first_floor_pos() -> Vector2:
	# Scan for floors
	var floors = []
	for y in range(CHUNK_SIZE):
		for x in range(CHUNK_SIZE):
			if logical_grid[y][x] == TileType.FLOOR:
				floors.append(Vector2(x * TILE_SIZE + 8, y * TILE_SIZE + 8))
	
	if floors.size() > 0:
		return global_position + floors[randi() % floors.size()]
		
	return global_position + Vector2(128, 128) # Fallback center

func find_closest_floor_pos(target_global: Vector2) -> Vector2:
	var local = target_global - global_position
	var entry_x = clamp(int(local.x / TILE_SIZE), 0, CHUNK_SIZE - 1)
	var entry_y = clamp(int(local.y / TILE_SIZE), 0, CHUNK_SIZE - 1)
	
	# 1. Exact interior check
	if logical_grid[entry_y][entry_x] == TileType.FLOOR:
		return target_global
		
	# 2. Expanding Search (Breadth-First Style Rings)
	# Check rings 1 up to 10 tiles away
	for r in range(1, 11):
		for oy in range(-r, r + 1):
			for ox in range(-r, r + 1):
				# Only check perimeter of the current ring for efficiency
				if abs(ox) != r and abs(oy) != r:
					continue
					
				var tx = entry_x + ox
				var ty = entry_y + oy
				
				# Boundary & Tile Validation
				if tx >= 0 and tx < CHUNK_SIZE and ty >= 0 and ty < CHUNK_SIZE:
					if logical_grid[ty][tx] == TileType.FLOOR:
						# Found closest safe interior floor!
						# Return center of that tile with a small randomness to avoid perfect stacking
						var final_pos = global_position + Vector2(tx * TILE_SIZE + 8, ty * TILE_SIZE + 8)
						final_pos += Vector2(randf_range(-4, 4), randf_range(-4, 4))
						return final_pos
						
	# 3. Ultimate Safety: Room Center
	return global_position + Vector2(128, 128)

func _spawn_enemies():
	if not enemy_scene or grid_pos == Vector2i.ZERO: return
	
	var wr = get_parent()
	if not wr: return
	
	for y in range(CHUNK_SIZE):
		for x in range(CHUNK_SIZE):
			if logical_grid[y][x] == TileType.FLOOR:
				if randf() < 0.006:
					var enemy_id = "e_%d_%d_%d_%d" % [grid_pos.x, grid_pos.y, x, y]
					
					if WorldManager and WorldManager.session_killed_enemies.has(enemy_id):
						continue
					
					var is_already_alive = false
					for e in get_tree().get_nodes_in_group("enemies"):
						if e.entity_id == enemy_id:
							is_already_alive = true
							break
					if is_already_alive: continue
					
					var e = enemy_scene.instantiate()
					e.entity_id = enemy_id
					e.died.connect(_on_enemy_died)
					
					e.global_position = global_position + Vector2(x * TILE_SIZE + 8, y * TILE_SIZE + 8)
					wr.add_child(e)

func _on_enemy_died(id: String):
	if WorldManager:
		WorldManager.notify_enemy_death(id)

func _process(_delta):
	# Elite Ambush Logic: Disabled - Elites now spawn immediately on chunk load
	pass

func trigger_lockdown():
	if elite_active: return
	elite_active = true
	can_despawn = false
	print("WorldChunk: TRIGGERING ELITE LOCKDOWN in chunk ", grid_pos)
	
	_generate_from_pattern()
	_generate_collisions()
	
	_spawn_elite()

func _spawn_elite():
	var wr = get_parent()
	if not wr: return
	
	# Randomly select between the two available elites
	var chosen_scene = elite_spider_scene if randf() < 0.5 else elite_crab_scene
	var elite = chosen_scene.instantiate()
	
	elite.global_position = global_position + Vector2(128, 128)
	elite.died.connect(_on_elite_died)
	wr.add_child(elite)
	print("WorldChunk: ELITE LOCKDOWN ACTIVE (", elite.name, ") in chunk ", grid_pos)

func _on_elite_died(_id):
	print("WorldChunk: ELITE DEFEATED - Opening exits!")
	if WorldManager:
		WorldManager.mark_elite_as_defeated()
	
	elite_active = false
	elite_defeated_in_chunk = true
	can_despawn = true
	
	_generate_from_pattern()
	_generate_collisions()
