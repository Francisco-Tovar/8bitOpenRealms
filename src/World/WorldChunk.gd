extends Node2D
class_name WorldChunk

## GRID CONFIGURATION
const CHUNK_SIZE = 16
const TILE_SIZE = 16

@export var biome: Biome

## PATTERN DICTIONARY (Final 10 Curated Rooms)
# Static patterns removed in favor of RoomGenerator.gd algorithm

enum TileType { ROOF, FLOOR, WALL, ENTRY, FACADE, SHADOW }

var grid_pos: Vector2i = Vector2i.ZERO
var map_layer: TileMapLayer
var static_body: StaticBody2D
var artifact_scene = preload("res://src/Items/ArtifactItem.tscn")
var elite_scorpion_scene = preload("res://src/Enemies/EliteScorpion.tscn")
var elite_crab_scene = preload("res://src/Enemies/EliteCrab.tscn")
var crab_scene = preload("res://src/Enemies/Crab.tscn")
var minotaur_scene = preload("res://src/Bosses/Minotaur.tscn")
var breakable_scene = preload("res://src/World/BreakableObject.tscn")
var torch_scene = preload("res://src/World/Torch.tscn")


var is_elite_room: bool = false
var can_despawn: bool = true # Elite rooms set this to false
var elite_active: bool = false
var elite_defeated_in_chunk: bool = false
var ignore_neighbor_seals: bool = false
var _chunk_rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Logical Buffer
var logical_grid: Array = []
var internal_state: Dictionary = { 
	"opened_chests": [], 
	"broken_decorations": [],
	"enemies_spawned": false
}

func get_state() -> Dictionary:
	internal_state["is_elite_room"] = is_elite_room
	internal_state["elite_defeated_in_chunk"] = elite_defeated_in_chunk
	return internal_state

func set_state(state: Dictionary) -> void:
	# Only restore data here — initialize() handles all generation
	if state.has("opened_chests"):
		internal_state["opened_chests"] = state["opened_chests"]
	if state.has("is_elite_room"):
		is_elite_room = state["is_elite_room"]
	if state.has("elite_defeated_in_chunk"):
		elite_defeated_in_chunk = state["elite_defeated_in_chunk"]
	if state.has("broken_decorations"):
		internal_state["broken_decorations"] = state["broken_decorations"]
	if state.has("enemies_spawned"):
		internal_state["enemies_spawned"] = state["enemies_spawned"]
	if state.has("saved_pattern"):
		internal_state["saved_pattern"] = state["saved_pattern"]
	if state.has("is_boss_arena"):
		internal_state["is_boss_arena"] = state["is_boss_arena"]
	if state.has("sub_type"):
		internal_state["sub_type"] = state["sub_type"]
	if state.has("arena_id"):
		internal_state["arena_id"] = state["arena_id"]
	
	# Boss arena: clear procedural pattern so initialize() generates the boss layout
	var is_new_boss_arena = internal_state.get("is_boss_arena", false) and not state.get("saved_pattern", []).size() > 0
	if is_new_boss_arena:
		internal_state.erase("saved_pattern")


func _ready():
	if not biome:
		biome = Biome.new()
		
	if has_node("GridLineX"): $GridLineX.visible = false	
	if has_node("GridLineY"): $GridLineY.visible = false

func _setup_layer():
	if has_node("TileMapLayer"):
		map_layer = $TileMapLayer
	else:
		map_layer = TileMapLayer.new()
		map_layer.name = "TileMapLayer"
		add_child(map_layer)
	
	map_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	
	if WorldManager:
		_chunk_rng.seed = hash(Vector3(pos.x, pos.y, WorldManager.world_seed))
	else:
		_chunk_rng.seed = hash(Vector2(pos.x, pos.y))
	
	_generate_from_pattern()
	_generate_collisions()

	if internal_state.get("is_boss_arena", false):
		print("WorldChunk: Boss Arena [%s] created at %s" % [internal_state.get("sub_type"), pos])
		return 

	_spawn_enemies()
	_spawn_decorations()

func _spawn_decorations() -> void:
	# Ignore boss rooms
	if internal_state.get("is_boss_arena", false): return
	
	var rng = RandomNumberGenerator.new()
	var chunk_seed = grid_pos.x * 374761393 + grid_pos.y * 668265263
	rng.seed = chunk_seed
	
	# Spawn breakables on random floor tiles (approx 1% chance per floor tile)
	for y in range(1, CHUNK_SIZE - 1):
		for x in range(1, CHUNK_SIZE - 1):
			if logical_grid[y][x] == TileType.FLOOR:
				var deco_id = "deco_%d_%d" % [x, y]
				if not internal_state["broken_decorations"].has(deco_id):
					if rng.randf() < 0.01:
						var obj = breakable_scene.instantiate()
						obj.position = Vector2(x * TILE_SIZE + 8, y * TILE_SIZE + 8)
						add_child(obj)
						# Connect to know when it's broken
						if obj.has_signal("broken"):
							obj.broken.connect(func(): _on_decoration_broken(deco_id))
						elif obj.has_signal("tree_exited"):
							obj.tree_exited.connect(func(): _on_decoration_broken(deco_id))
					
	# Spawn torches on walls and facades (approx 5-10% chance)
	var torch_positions = []
	for y in range(1, CHUNK_SIZE - 1):
		for x in range(1, CHUNK_SIZE - 1):
			var tile = logical_grid[y][x]
			var can_place_torch = true
			for t_pos in torch_positions:
				if t_pos.y == y and abs(t_pos.x - x) < 3:
					can_place_torch = false
					break
			
			if not can_place_torch: continue

			if tile == TileType.WALL:
				# Check if there is floor below (north wall)
				if y + 1 < CHUNK_SIZE and logical_grid[y+1][x] == TileType.FLOOR:
					if rng.randf() < 0.08:
						var torch = torch_scene.instantiate()
						torch.position = Vector2(x * TILE_SIZE + 8, y * TILE_SIZE + 8)
						add_child(torch)
						torch_positions.append(Vector2i(x, y))
			elif tile == TileType.FACADE:
				# Spawn on facades with 14% chance for lush warm SOUL-style lighting
				if rng.randf() < 0.14:
					var torch = torch_scene.instantiate()
					torch.position = Vector2(x * TILE_SIZE + 8, y * TILE_SIZE + 8)
					add_child(torch)
					torch_positions.append(Vector2i(x, y))

func _on_decoration_broken(id: String):
	if not internal_state["broken_decorations"].has(id):
		internal_state["broken_decorations"].append(id)

func _generate_from_pattern() -> void:
	if biome and biome.tileset and map_layer.tile_set != biome.tileset:
		map_layer.tile_set = biome.tileset
		
	var ts = map_layer.tile_set
	var source_id = 0
	if ts:
		if ts.tile_size.x > 0:
			var ts_scale: float = float(TILE_SIZE) / float(ts.tile_size.x)
			map_layer.scale = Vector2(ts_scale, ts_scale)
		source_id = ts.get_source_id(0)
		if source_id == -1: source_id = 0
		
	var pattern: Array[String] = []
	
	if internal_state.get("saved_pattern", []).size() > 0:
		pattern = internal_state["saved_pattern"].duplicate()
	elif internal_state.get("is_boss_arena", false):
		var base_pattern = create_boss_wall_pattern(internal_state.get("sub_type", ""))
		internal_state["saved_pattern"] = base_pattern
		pattern = base_pattern.duplicate()
	else:
		# Use Procedural Room Generator with isolated per-chunk RNG (never reseed global RNG)
		# Starting room (0,0) must always have all exits open
		var is_spawn = (grid_pos == Vector2i.ZERO)
		var base_pattern = RoomGenerator.generate_random_room(is_spawn, _chunk_rng)
		internal_state["saved_pattern"] = base_pattern
		pattern = base_pattern.duplicate()
	
	# --- NEIGHBOR TILECHECK (Dynamic Sealing) ---
	if WorldManager and not ignore_neighbor_seals:
		# North Edge (y=0)
		var north_pos = grid_pos + Vector2i(0, -1)
		if WorldManager.active_chunks.has(north_pos):
			var n = WorldManager.active_chunks[north_pos]
			if n.logical_grid.size() > 15:
				if north_pos == Vector2i.ZERO:
					# Force open corridor toward spawn room (border + 2 rows deep)
					for open_x in range(6, 10):
						pattern[0] = pattern[0].substr(0, open_x) + "+" + pattern[0].substr(open_x + 1)
						pattern[1] = pattern[1].substr(0, open_x) + "." + pattern[1].substr(open_x + 1)
						pattern[2] = pattern[2].substr(0, open_x) + "." + pattern[2].substr(open_x + 1)
					# Wall flanks for the corridor (only if there was no floor there)
					for flank_y in range(0, 3):
						if pattern[flank_y][5] == "O": pattern[flank_y] = pattern[flank_y].substr(0, 5) + "#" + pattern[flank_y].substr(6)
						if pattern[flank_y][10] == "O": pattern[flank_y] = pattern[flank_y].substr(0, 10) + "#" + pattern[flank_y].substr(11)
				else:
					var need_seal = false
					for check_x in range(6, 10):
						if pattern[0][check_x] == "+" and (n.logical_grid[15][check_x] == TileType.ROOF or n.logical_grid[15][check_x] == TileType.WALL): need_seal = true
						elif (pattern[0][check_x] == "O" or pattern[0][check_x] == "#") and (n.logical_grid[15][check_x] == TileType.FLOOR or n.logical_grid[15][check_x] == TileType.ENTRY): need_seal = true
					if need_seal:
						for seal_x in range(5, 11):
							pattern[0] = pattern[0].substr(0, seal_x) + "#" + pattern[0].substr(seal_x + 1)
						
		# South Edge (y=15)
		var south_pos = grid_pos + Vector2i(0, 1)
		if WorldManager.active_chunks.has(south_pos):
			var n = WorldManager.active_chunks[south_pos]
			if n.logical_grid.size() > 0:
				if south_pos == Vector2i.ZERO:
					for open_x in range(6, 10):
						pattern[15] = pattern[15].substr(0, open_x) + "+" + pattern[15].substr(open_x + 1)
						pattern[14] = pattern[14].substr(0, open_x) + "." + pattern[14].substr(open_x + 1)
						pattern[13] = pattern[13].substr(0, open_x) + "." + pattern[13].substr(open_x + 1)
					for flank_y in range(13, 16):
						if pattern[flank_y][5] == "O": pattern[flank_y] = pattern[flank_y].substr(0, 5) + "#" + pattern[flank_y].substr(6)
						if pattern[flank_y][10] == "O": pattern[flank_y] = pattern[flank_y].substr(0, 10) + "#" + pattern[flank_y].substr(11)
				else:
					var need_seal = false
					for check_x in range(6, 10):
						if pattern[15][check_x] == "+" and (n.logical_grid[0][check_x] == TileType.ROOF or n.logical_grid[0][check_x] == TileType.WALL): need_seal = true
						elif (pattern[15][check_x] == "O" or pattern[15][check_x] == "#") and (n.logical_grid[0][check_x] == TileType.FLOOR or n.logical_grid[0][check_x] == TileType.ENTRY): need_seal = true
					if need_seal:
						for seal_x in range(5, 11):
							pattern[15] = pattern[15].substr(0, seal_x) + "#" + pattern[15].substr(seal_x + 1)
						
		# West Edge (x=0)
		var west_pos = grid_pos + Vector2i(-1, 0)
		if WorldManager.active_chunks.has(west_pos):
			var n = WorldManager.active_chunks[west_pos]
			if n.logical_grid.size() > 10:
				if west_pos == Vector2i.ZERO:
					for open_y in range(6, 10):
						pattern[open_y] = "+" + pattern[open_y].substr(1)
						pattern[open_y] = pattern[open_y][0] + "." + pattern[open_y].substr(2)
						pattern[open_y] = pattern[open_y].substr(0, 2) + "." + pattern[open_y].substr(3)
					# Wall flanks for the corridor
					for flank_x in range(0, 3):
						if pattern[5][flank_x] == "O": pattern[5] = pattern[5].substr(0, flank_x) + "#" + pattern[5].substr(flank_x + 1)
						if pattern[10][flank_x] == "O": pattern[10] = pattern[10].substr(0, flank_x) + "#" + pattern[10].substr(flank_x + 1)
				else:
					var need_seal = false
					for check_y in range(6, 10):
						if pattern[check_y][0] == "+" and (n.logical_grid[check_y][15] == TileType.ROOF or n.logical_grid[check_y][15] == TileType.WALL): need_seal = true
						elif (pattern[check_y][0] == "O" or pattern[check_y][0] == "#") and (n.logical_grid[check_y][15] == TileType.FLOOR or n.logical_grid[check_y][15] == TileType.ENTRY): need_seal = true
					if need_seal:
						for seal_y in range(5, 11):
							pattern[seal_y] = pattern[seal_y].substr(0, 0) + "#" + pattern[seal_y].substr(1)
						
		# East Edge (x=15)
		var east_pos = grid_pos + Vector2i(1, 0)
		if WorldManager.active_chunks.has(east_pos):
			var n = WorldManager.active_chunks[east_pos]
			if n.logical_grid.size() > 10:
				if east_pos == Vector2i.ZERO:
					for open_y in range(6, 10):
						pattern[open_y] = pattern[open_y].substr(0, 15) + "+" + pattern[open_y].substr(16)
						pattern[open_y] = pattern[open_y].substr(0, 14) + "." + pattern[open_y].substr(15)
						pattern[open_y] = pattern[open_y].substr(0, 13) + "." + pattern[open_y].substr(14)
					for flank_x in range(13, 16):
						if pattern[5][flank_x] == "O": pattern[5] = pattern[5].substr(0, flank_x) + "#" + pattern[5].substr(flank_x + 1)
						if pattern[10][flank_x] == "O": pattern[10] = pattern[10].substr(0, flank_x) + "#" + pattern[10].substr(flank_x + 1)
				else:
					var need_seal = false
					for check_y in range(6, 10):
						if pattern[check_y][15] == "+" and (n.logical_grid[check_y][0] == TileType.ROOF or n.logical_grid[check_y][0] == TileType.WALL): need_seal = true
						elif (pattern[check_y][15] == "O" or pattern[check_y][15] == "#") and (n.logical_grid[check_y][0] == TileType.FLOOR or n.logical_grid[check_y][0] == TileType.ENTRY): need_seal = true
					if need_seal:
						for seal_y in range(5, 11):
							pattern[seal_y] = pattern[seal_y].substr(0, 15) + "#" + pattern[seal_y].substr(16)
						
	# --- ELITE LOCKDOWN (Force Sealing) ---
	if elite_active:
		# Seal all 4 directions if they are exits
		for seal_x in range(5, 11):
			if pattern[0][seal_x] in ["+", "O"]: 
				pattern[0] = pattern[0].substr(0, seal_x) + "#" + pattern[0].substr(seal_x + 1)
			if pattern[15][seal_x] in ["+", "O"]: 
				pattern[15] = pattern[15].substr(0, seal_x) + "#" + pattern[15].substr(seal_x + 1)
		for seal_y in range(5, 11):
			if pattern[seal_y][0] in ["+", "O"]: 
				pattern[seal_y] = pattern[seal_y].substr(0, 0) + "#" + pattern[seal_y].substr(1)
			if pattern[seal_y][15] in ["+", "O"]: 
				pattern[seal_y] = pattern[seal_y].substr(0, 15) + "#" + pattern[seal_y].substr(16)
	# --------------------------------------------
	
	# --------------------------------------------
	
	# Initialize logical grid
	logical_grid.clear()
	for y in range(CHUNK_SIZE):
		logical_grid.append([])
		for x in range(CHUNK_SIZE):
			logical_grid[y].append(TileType.ROOF)
	
	# USE STABLE RNG for visual variations so they don't change on refresh
	var base_seed = hash(grid_pos)
	var rng = RandomNumberGenerator.new()
	
	# Parse ASCII and Set Cells Directly
	for y in range(CHUNK_SIZE):
		var row_str = pattern[y]
		for x in range(CHUNK_SIZE):
			var tile_char = row_str[x]
			var cell_pos = Vector2i(x, y)
			
			# SEED RNG specifically for this tile to prevent sequence shifting
			rng.seed = base_seed + (y * CHUNK_SIZE + x)
			
			var atlas_coords = biome.get_tile_for_character(self, pattern, logical_grid, x, y, tile_char, rng)
			map_layer.set_cell(cell_pos, source_id, atlas_coords)

func _is_floor_at(pattern: Array[String], x: int, y: int) -> bool:
	if x >= 0 and x < CHUNK_SIZE and y >= 0 and y < CHUNK_SIZE:
		return pattern[y][x] == "." or pattern[y][x] == "+"
	
	# Check Neighbor chunks
	if not WorldManager: return false
	var n_pos = grid_pos
	var nx = x
	var ny = y
	if x < 0: n_pos.x -= 1; nx = CHUNK_SIZE - 1
	elif x >= CHUNK_SIZE: n_pos.x += 1; nx = 0
	if y < 0: n_pos.y -= 1; ny = CHUNK_SIZE - 1
	elif y >= CHUNK_SIZE: n_pos.y += 1; ny = 0
	
	if WorldManager.active_chunks.has(n_pos):
		var n = WorldManager.active_chunks[n_pos]
		if n.logical_grid.size() > ny and n.logical_grid[ny].size() > nx:
			var n_type = n.logical_grid[ny][nx]
			# Shadows and Facades are logically floors for wall connections
			return n_type == TileType.FLOOR or n_type == TileType.ENTRY or n_type == TileType.SHADOW or n_type == TileType.FACADE
	return false

func _is_wall_at(pattern: Array[String], x: int, y: int) -> bool:
	if x >= 0 and x < CHUNK_SIZE and y >= 0 and y < CHUNK_SIZE:
		return pattern[y][x] == "#" or pattern[y][x] == "O"
	
	# Check Neighbor chunks
	if not WorldManager: return false
	var n_pos = grid_pos
	var nx = x
	var ny = y
	if x < 0: n_pos.x -= 1; nx = CHUNK_SIZE - 1
	elif x >= CHUNK_SIZE: n_pos.x += 1; nx = 0
	if y < 0: n_pos.y -= 1; ny = CHUNK_SIZE - 1
	elif y >= CHUNK_SIZE: n_pos.y += 1; ny = 0
	
	if WorldManager.active_chunks.has(n_pos):
		var n = WorldManager.active_chunks[n_pos]
		if n.logical_grid.size() > ny and n.logical_grid[ny].size() > nx:
			var n_type = n.logical_grid[ny][nx]
			# Roofs are visually walls. Facades are logically floors.
			return n_type == TileType.WALL or n_type == TileType.ROOF
	return false

func _is_facade_at(pattern: Array[String], x: int, y: int) -> bool:
	if x >= 0 and x < CHUNK_SIZE and y >= 0 and y < CHUNK_SIZE:
		# A facade is a floor tile with a wall to the north and floor to the south
		return (pattern[y][x] == "." or pattern[y][x] == "+") and \
			   _is_wall_at(pattern, x, y - 1) and \
			   _is_floor_at(pattern, x, y + 1)
	
	# Check Neighbor chunks
	if not WorldManager: return false
	var n_pos = grid_pos
	var nx = x
	var ny = y
	if x < 0: n_pos.x -= 1; nx = CHUNK_SIZE - 1
	elif x >= CHUNK_SIZE: n_pos.x += 1; nx = 0
	if y < 0: n_pos.y -= 1; ny = CHUNK_SIZE - 1
	elif y >= CHUNK_SIZE: n_pos.y += 1; ny = 0
	
	if WorldManager.active_chunks.has(n_pos):
		var n = WorldManager.active_chunks[n_pos]
		if n.logical_grid.size() > ny and n.logical_grid[ny].size() > nx:
			return n.logical_grid[ny][nx] == TileType.FACADE
	return false

func create_boss_wall_pattern(type: String) -> Array[String]:
	var pattern: Array[String] = []
	for y in range(CHUNK_SIZE):
		var row = ""
		for x in range(CHUNK_SIZE):
			var tile = "."
			var is_wall = false
			if type.contains("T") and y == 0:
				if x >= 6 and x <= 9: tile = "+"
				else: is_wall = true
			if type.contains("B") and y == 15: 
				if x >= 6 and x <= 9: tile = "+"
				else: is_wall = true
			if type.contains("L") and x == 0:
				if y >= 6 and y <= 9: tile = "+"
				else: is_wall = true
			if type.contains("R") and x == 15:
				if y >= 6 and y <= 9: tile = "+"
				else: is_wall = true
			
			if is_wall:
				tile = "#"
			
			row += tile
		pattern.append(row)
	return pattern

func _generate_collisions():
	if not static_body: return
	
	# Clear old collisions (Crucial for lockdown lift)
	for child in static_body.get_children():
		child.queue_free()
		
	var pattern = internal_state.get("saved_pattern", [])
	
	for y in range(CHUNK_SIZE):
		var start_x_solid = -1
		var start_x_facade = -1
		
		for x in range(CHUNK_SIZE):
			var type = logical_grid[y][x]
			var is_solid = (type == TileType.WALL or type == TileType.ROOF)
			var is_facade = (type == TileType.FACADE)
			
			# SOLID COLLISION GROUPING
			if is_solid:
				if start_x_solid == -1: start_x_solid = x
			else:
				if start_x_solid != -1:
					_add_collision_rect(start_x_solid, x - 1, y)
					start_x_solid = -1
			
			# FACADE COLLISION GROUPING (Half-height)
			if is_facade:
				if start_x_facade == -1: start_x_facade = x
			else:
				if start_x_facade != -1:
					_add_facade_collision_rect(start_x_facade, x - 1, y)
					start_x_facade = -1
					
		# Clean up ends of rows
		if start_x_solid != -1:
			_add_collision_rect(start_x_solid, 15, y)
		if start_x_facade != -1:
			_add_facade_collision_rect(start_x_facade, 15, y)

func _add_collision_rect(x1: int, x2: int, y: int) -> void:
	var width_tiles = (x2 - x1) + 1
	var shape = RectangleShape2D.new()
	shape.size = Vector2(width_tiles * TILE_SIZE, TILE_SIZE)
	var col_node = CollisionShape2D.new()
	col_node.shape = shape
	col_node.position = Vector2(x1 * TILE_SIZE + (width_tiles * TILE_SIZE) / 2.0, y * TILE_SIZE + (TILE_SIZE / 2.0))
	static_body.add_child(col_node)

func _add_facade_collision_rect(x1: int, x2: int, y: int) -> void:
	var width_tiles = (x2 - x1) + 1
	var shape = RectangleShape2D.new()
	shape.size = Vector2(width_tiles * TILE_SIZE, TILE_SIZE / 2.0) # 8px height
	var col_node = CollisionShape2D.new()
	col_node.shape = shape
	# Shifted up to cover only the top half (4px from the top of the tile)
	col_node.position = Vector2(x1 * TILE_SIZE + (width_tiles * TILE_SIZE) / 2.0, y * TILE_SIZE + (TILE_SIZE / 4.0))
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

#func _spawn_enemies():
	#if not enemy_scene or grid_pos == Vector2i.ZERO: return
	#
	#var wr = get_parent()
	#if not wr: return
	#
	#for y in range(CHUNK_SIZE):
		#for x in range(CHUNK_SIZE):
			#if logical_grid[y][x] == TileType.FLOOR:
				#if randf() < 0.006:
					#var enemy_id = "e_%d_%d_%d_%d" % [grid_pos.x, grid_pos.y, x, y]
					#
					#if WorldManager and WorldManager.session_killed_enemies.has(enemy_id):
						#continue
					#
					#var is_already_alive = false
					#for e in get_tree().get_nodes_in_group("enemies"):
						#if e.entity_id == enemy_id:
							#is_already_alive = true
							#break
					#if is_already_alive: continue
					#
					## 5% Araña Elite, 10% Cangrejo Elite
					#var roll = randf()
					#var e
					#if roll < 0.10: # Cangrejo (10%)
						#e = elite_crab_scene.instantiate()
						#e.died.connect(_on_elite_died)
					#elif roll < 0.15: # Araña (5%, de 0.10 a 0.15)
						#e = elite_scorpion_scene.instantiate()
						#e.died.connect(_on_elite_died)
					#else: # Normal (85%)
						#e = enemy_scene.instantiate()
						#e.died.connect(_on_enemy_died)
					#
					#e.entity_id = enemy_id
					#e.global_position = global_position + Vector2(x * TILE_SIZE + 8, y * TILE_SIZE + 8)
					#wr.add_child(e)
func _spawn_enemies():
	if grid_pos == Vector2i.ZERO: return
	if internal_state.get("enemies_spawned", false): return
	
	internal_state["enemies_spawned"] = true
	
	var wr = get_parent()
	
	for y in range(CHUNK_SIZE):
		for x in range(CHUNK_SIZE):
			if logical_grid[y][x] == TileType.FLOOR:
				# Base group spawn probability (Increased to 2.0%)
				if _chunk_rng.randf() < 0.02: 
					var enemy_id = "e_%d_%d_%d_%d" % [grid_pos.x, grid_pos.y, x, y]
					if WorldManager and WorldManager.session_killed_enemies.has(enemy_id): continue

					var roll = _chunk_rng.randf()
					var e = null
					
					var is_elite = roll < 0.12
					if is_elite: # 12% Elite
						if biome and biome.elite_enemy_scenes.size() > 0:
							var scene = biome.elite_enemy_scenes[_chunk_rng.randi() % biome.elite_enemy_scenes.size()]
							e = scene.instantiate()
						else:
							e = Instantiate.EliteScorpion() if _chunk_rng.randf() < 0.5 else Instantiate.EliteCrab()
						e.died.connect(_on_elite_died)
					else: # 88% Basic
						if biome and biome.basic_enemy_scenes.size() > 0:
							var scene = biome.basic_enemy_scenes[_chunk_rng.randi() % biome.basic_enemy_scenes.size()]
							e = scene.instantiate()
						else:
							e = Instantiate.Crab()
						e.died.connect(_on_enemy_died)

					e.entity_id = enemy_id
					
					# Level scales faster: +1 per 3 chunks from origin
					var dist_from_origin = grid_pos.length()
					e.level = 1 + int(floor(dist_from_origin / 3.0))
					
					# Added small random jitter to prevent perfect stacking at spawn
					var spawn_offset = Vector2(_chunk_rng.randf_range(-8, 8), _chunk_rng.randf_range(-8, 8))
					e.global_position = global_position + Vector2(x * TILE_SIZE + 8, y * TILE_SIZE + 8) + spawn_offset
					wr.add_child(e)

# func _create_elite_instance() no longer needed, replaced by Instantiate singleton

func _on_enemy_died(id: String):
	if WorldManager:
		WorldManager.notify_enemy_death(id)

func _process(_delta):
	# Boss Arena Ambush Logic (Elites no longer trigger lockdown and roam free)
	if internal_state.get("is_boss_arena", false) and not elite_active and not elite_defeated_in_chunk:
		var players = get_tree().get_nodes_in_group("player")
		if players.is_empty(): return
		var p = players[0]
		
		# Check if player is inside the "trigger zone" (within the 256x256 chunk, with 32px safety margin)
		var local_pos = p.global_position - global_position
		if local_pos.x > 32 and local_pos.x < 224 and local_pos.y > 32 and local_pos.y < 224:
			trigger_lockdown()

func trigger_lockdown(propagate: bool = true):
	if elite_active: return
	
	if propagate and internal_state.get("is_boss_arena", false) and internal_state.has("arena_id"):
		if WorldManager:
			WorldManager.trigger_megastructure_lockdown(internal_state["arena_id"])
			return

	elite_active = true
	can_despawn = false
	
	_generate_from_pattern()
	_generate_collisions()
	
	# Force neighbor regeneration to seal their side of the doors
	for dir in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		if WorldManager.active_chunks.has(grid_pos + dir):
			var n = WorldManager.active_chunks[grid_pos + dir]
			if not n.internal_state.get("is_boss_arena", false):
				n._generate_from_pattern()
				n._generate_collisions()
	
	if internal_state.get("is_boss_arena", false):
		print("WorldChunk: Boss Arena sealed. Ready for boss spawn logic.")
		if internal_state.get("sub_type") == "TL":
			_spawn_boss()



# Elite Spawning handled within _spawn_enemies()

func _on_elite_died(_id):
	if WorldManager:
		WorldManager.mark_elite_as_defeated()
	
	elite_defeated_in_chunk = true
	can_despawn = true
	
	_generate_from_pattern()
	_generate_collisions()

func _spawn_boss():
	var wr = get_parent()
	if not wr: return
	
	var boss = null
	if biome and biome.boss_scene:
		boss = biome.boss_scene.instantiate()
		boss.level = 10
	else:
		boss = Instantiate.Minotaur(10)
		
	# Spawn in the center of the 2x2 arena (boundary of the 4 chunks)
	boss.global_position = global_position + Vector2(256, 256) 
	boss.died.connect(_on_boss_died)
	wr.add_child(boss)
	print("WorldChunk: BOSS SPAWNED: ", boss.name)
	
	# Add Arena Light
	_add_boss_arena_light(wr, boss.global_position)

func _add_boss_arena_light(wr: Node, center: Vector2):
	var light = PointLight2D.new()
	light.name = "BossArenaLight"
	light.global_position = center
	light.energy = 0.85
	light.color = Color(1.0, 0.76, 0.42, 1.0) # Warm golden-amber boss arena glow
	
	var grad = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.85])
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(0, 0, 0, 0)])
	
	var tex = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 512
	tex.height = 512
	
	light.texture = tex
	light.texture_scale = 1.1 # Slightly larger than the 512x512 arena to ensure coverage
	wr.add_child(light)

func _on_boss_died(_id):
	print("WorldChunk: BOSS DEFEATED - Opening Mega-Arena!")
	if WorldManager:
		WorldManager.mark_boss_as_defeated()
	
	elite_active = false
	elite_defeated_in_chunk = true
	can_despawn = true
	
	# Open this chunk
	_generate_from_pattern()
	_generate_collisions()
	
	# Open other chunks in the same arena
	if internal_state.has("arena_id") and WorldManager:
		WorldManager.clear_boss_arena_lockdown(internal_state["arena_id"])
