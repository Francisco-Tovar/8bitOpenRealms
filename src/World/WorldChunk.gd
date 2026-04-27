extends Node2D
class_name WorldChunk

## GRID CONFIGURATION
const CHUNK_SIZE = 16
const TILE_SIZE = 16

## ATLAS COORDINATES (Verified Stable)
const ATLAS_ROOF = Vector2i(0, 0)  # tile_0000
const ATLAS_FLOOR = Vector2i(0, 4) # tile_0048
const ATLAS_FLOOR_VAR1 = Vector2i(1, 4) # tile_0049
const ATLAS_FLOOR_VAR2 = Vector2i(6, 3) # tile_0042
const ATLAS_WALL = Vector2i(4, 3)  # tile_0040
const ATLAS_WALL_CORNER_TL = Vector2i(4, 0)
const ATLAS_WALL_CORNER_TR = Vector2i(5, 0)
const ATLAS_WALL_CORNER_BL = Vector2i(4, 1)
const ATLAS_WALL_CORNER_BR = Vector2i(5, 1)
const ATLAS_WALL_TOP = Vector2i(2, 2)
const ATLAS_WALL_BOTTOM = Vector2i(2, 0)
const ATLAS_WALL_LEFT = Vector2i(3, 1)
const ATLAS_WALL_RIGHT = Vector2i(1, 1)
const ATLAS_WALL_INNER_TL = Vector2i(3, 2)
const ATLAS_WALL_INNER_TR = Vector2i(1, 2)
const ATLAS_WALL_INNER_BL = Vector2i(3, 0)
const ATLAS_WALL_INNER_BR = Vector2i(1, 0)

## SHADOWS & FACADES
const ATLAS_SHADOW = Vector2i(5, 4)
const ATLAS_SHADOW_PLAIN = Vector2i(2, 4)
const ATLAS_SHADOW_DETAIL = Vector2i(3, 4)
const ATLAS_SHADOW_CORNER = Vector2i(4, 4)
const ATLAS_SHADOW_STD = Vector2i(1, 5)
const ATLAS_SHADOW_VAR = Vector2i(2, 5)
const ATLAS_FACADE_L_CORNER = Vector2i(9, 4)
const ATLAS_FACADE_R_CORNER = Vector2i(11, 4)
const ATLAS_WALL_ALT_BRICK = Vector2i(2, 1)
const ATLAS_WALL_GRATE = Vector2i(4, 2)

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
	
	var was_boss_arena = internal_state.get("is_boss_arena", false)
	if state.has("is_boss_arena"):
		internal_state["is_boss_arena"] = state["is_boss_arena"]
	if state.has("sub_type"):
		internal_state["sub_type"] = state["sub_type"]
	if state.has("arena_id"):
		internal_state["arena_id"] = state["arena_id"]
		
	# Force redraw if this is a boss arena and we haven't generated the boss pattern yet
	if internal_state.get("is_boss_arena", false) and not was_boss_arena:
		internal_state.erase("saved_pattern") # Clear procedural fallback
		_generate_from_pattern()
		_generate_collisions()

func _ready():
	if has_node("GridLineX"): $GridLineX.visible = true	
	if has_node("GridLineY"): $GridLineY.visible = true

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
	
	if WorldManager:
		seed(hash(Vector3(pos.x, pos.y, WorldManager.world_seed)))
	else:
		seed(hash(Vector2(pos.x, pos.y)))
	
	_generate_from_pattern()
	_generate_collisions()

	if internal_state.get("is_boss_arena", false):
		print("WorldChunk: Boss Arena [%s] created at %s" % [internal_state.get("sub_type"), pos])
		return 

	if is_elite_room:
		add_to_group("elite_rooms")
		if not elite_defeated_in_chunk:
			_spawn_elite()
			return # Evitamos que spawneen enemigos normales encima del elite

	_spawn_enemies()

func _generate_from_pattern() -> void:
	var ts = map_layer.tile_set
	var source_id = 0
	if ts:
		source_id = ts.get_source_id(0)
		if source_id == -1: source_id = 0
		
	var pattern: Array[String] = []
	
	if internal_state.get("saved_pattern", []).size() > 0:
		pattern = internal_state["saved_pattern"]
	elif internal_state.get("is_boss_arena", false):
		pattern = create_boss_wall_pattern(internal_state.get("sub_type", ""))
		internal_state["saved_pattern"] = pattern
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
	
	# --- NEIGHBOR TILECHECK (Dynamic Sealing) ---
	if WorldManager:
		# North Edge (y=0)
		if WorldManager.active_chunks.has(grid_pos + Vector2i(0, -1)):
			var n = WorldManager.active_chunks[grid_pos + Vector2i(0, -1)]
			if n.logical_grid.size() > 15:
				var need_seal = false
				for check_x in range(6, 10):
					if pattern[0][check_x] == "+" and n.logical_grid[15][check_x] == TileType.ROOF: need_seal = true
					elif pattern[0][check_x] == "O" and (n.logical_grid[15][check_x] == TileType.FLOOR or n.logical_grid[15][check_x] == TileType.ENTRY): need_seal = true
				if need_seal:
					for seal_x in range(5, 11):
						pattern[0] = pattern[0].substr(0, seal_x) + "#" + pattern[0].substr(seal_x + 1)
						
		# South Edge (y=15)
		if WorldManager.active_chunks.has(grid_pos + Vector2i(0, 1)):
			var n = WorldManager.active_chunks[grid_pos + Vector2i(0, 1)]
			if n.logical_grid.size() > 0:
				var need_seal = false
				for check_x in range(6, 10):
					if pattern[15][check_x] == "+" and n.logical_grid[0][check_x] == TileType.ROOF: need_seal = true
					elif pattern[15][check_x] == "O" and (n.logical_grid[0][check_x] == TileType.FLOOR or n.logical_grid[0][check_x] == TileType.ENTRY): need_seal = true
				if need_seal:
					for seal_x in range(5, 11):
						pattern[15] = pattern[15].substr(0, seal_x) + "#" + pattern[15].substr(seal_x + 1)
						
		# West Edge (x=0)
		if WorldManager.active_chunks.has(grid_pos + Vector2i(-1, 0)):
			var n = WorldManager.active_chunks[grid_pos + Vector2i(-1, 0)]
			if n.logical_grid.size() > 10:
				var need_seal = false
				for check_y in range(6, 10):
					if pattern[check_y][0] == "+" and n.logical_grid[check_y][15] == TileType.ROOF: need_seal = true
					elif pattern[check_y][0] == "O" and (n.logical_grid[check_y][15] == TileType.FLOOR or n.logical_grid[check_y][15] == TileType.ENTRY): need_seal = true
				if need_seal:
					for seal_y in range(5, 11):
						pattern[seal_y] = pattern[seal_y].substr(0, 0) + "#" + pattern[seal_y].substr(1)
						
		# East Edge (x=15)
		if WorldManager.active_chunks.has(grid_pos + Vector2i(1, 0)):
			var n = WorldManager.active_chunks[grid_pos + Vector2i(1, 0)]
			if n.logical_grid.size() > 10:
				var need_seal = false
				for check_y in range(6, 10):
					if pattern[check_y][15] == "+" and n.logical_grid[check_y][0] == TileType.ROOF: need_seal = true
					elif pattern[check_y][15] == "O" and (n.logical_grid[check_y][0] == TileType.FLOOR or n.logical_grid[check_y][0] == TileType.ENTRY): need_seal = true
				if need_seal:
					for seal_y in range(5, 11):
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
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(grid_pos)
	
	# Parse ASCII and Set Cells Directly
	for y in range(CHUNK_SIZE):
		var row_str = pattern[y]
		for x in range(CHUNK_SIZE):
			var tile_char = row_str[x]
			var cell_pos = Vector2i(x, y)
			var atlas_coords = ATLAS_ROOF
			
			match tile_char:
				".", "+":
					logical_grid[y][x] = TileType.FLOOR if tile_char == "." else TileType.ENTRY
					
					var is_facade = _is_wall_at(pattern, x, y - 1) and _is_floor_at(pattern, x, y + 1)
					if is_facade:
						logical_grid[y][x] = TileType.FACADE
						# Corner Facade checks
						var left_is_floor = _is_floor_at(pattern, x - 1, y)
						var right_is_floor = _is_floor_at(pattern, x + 1, y)
						var tl_diag_is_floor = _is_floor_at(pattern, x - 1, y - 1)
						var tr_diag_is_floor = _is_floor_at(pattern, x + 1, y - 1)
						
						if left_is_floor and tl_diag_is_floor:
							atlas_coords = ATLAS_FACADE_L_CORNER
						elif right_is_floor and tr_diag_is_floor:
							atlas_coords = ATLAS_FACADE_R_CORNER
						else:
							var f_roll = rng.randf()
							if f_roll < 0.05:
								atlas_coords = ATLAS_WALL_ALT_BRICK
							elif f_roll < 0.06:
								atlas_coords = ATLAS_WALL_GRATE
							else:
								atlas_coords = ATLAS_WALL
					else:
						# --- SHADOW LOGIC ---
						var north_is_facade = _is_facade_at(pattern, x, y - 1)
						var east_is_solid = _is_wall_at(pattern, x + 1, y) or _is_facade_at(pattern, x + 1, y)
						var ne_is_facade = _is_facade_at(pattern, x + 1, y - 1)
						
						if north_is_facade:
							logical_grid[y][x] = TileType.SHADOW
							# Is it the corner shadow (North is Facade, East is Wall/Facade)?
							var east_is_wall = _is_wall_at(pattern, x + 1, y) or _is_facade_at(pattern, x + 1, y)
							var ne_diag_is_wall = _is_wall_at(pattern, x + 1, y - 1) or _is_facade_at(pattern, x + 1, y - 1)
							
							if east_is_wall and ne_diag_is_wall:
								atlas_coords = ATLAS_SHADOW_CORNER
							else:
								# Standard horizontal shadow
								var s_roll = rng.randf()
								if s_roll < 0.05:
									atlas_coords = ATLAS_SHADOW_DETAIL
								else:
									atlas_coords = ATLAS_SHADOW_PLAIN
						elif east_is_solid:
							logical_grid[y][x] = TileType.SHADOW
							
							var use_corner = false
							var is_east_facade = _is_facade_at(pattern, x + 1, y)
							if not is_east_facade:
								var se_diag_is_solid = _is_wall_at(pattern, x + 1, y + 1) or _is_facade_at(pattern, x + 1, y + 1)
								if not se_diag_is_solid:
									use_corner = true
									
							if use_corner:
								atlas_coords = ATLAS_SHADOW # Bottom shadow corner
							else:
								var v_roll = rng.randf()
								if v_roll < 0.10: # 10% Var
									atlas_coords = ATLAS_SHADOW_VAR
								else: # 90% Std
									atlas_coords = ATLAS_SHADOW_STD
						elif ne_is_facade:
							# Diagonal shadow extension for facade corners
							logical_grid[y][x] = TileType.SHADOW
							atlas_coords = ATLAS_SHADOW
						else:
							logical_grid[y][x] = TileType.FLOOR if tile_char == "." else TileType.ENTRY
							var roll = rng.randf()
							if roll < 0.03:
								atlas_coords = ATLAS_FLOOR_VAR1
							elif roll < 0.04:
								atlas_coords = ATLAS_FLOOR_VAR2
							else:
								atlas_coords = ATLAS_FLOOR
				"#":
					var top_is_floor = _is_floor_at(pattern, x, y - 1)
					var bottom_is_floor = _is_floor_at(pattern, x, y + 1)
					var left_is_floor = _is_floor_at(pattern, x - 1, y)
					var right_is_floor = _is_floor_at(pattern, x + 1, y)
					
					var top_is_wall = _is_wall_at(pattern, x, y - 1)
					var bottom_is_wall = _is_wall_at(pattern, x, y + 1)
					var left_is_wall = _is_wall_at(pattern, x - 1, y)
					var right_is_wall = _is_wall_at(pattern, x + 1, y)
					
					var tl_diag_is_floor = _is_floor_at(pattern, x - 1, y - 1)
					var tr_diag_is_floor = _is_floor_at(pattern, x + 1, y - 1)
					var bl_diag_is_floor = _is_floor_at(pattern, x - 1, y + 1)
					var br_diag_is_floor = _is_floor_at(pattern, x + 1, y + 1)
					
					# 1. Outer Corners
					if top_is_floor and left_is_floor:
						atlas_coords = ATLAS_WALL_CORNER_TL
					elif top_is_floor and right_is_floor:
						atlas_coords = ATLAS_WALL_CORNER_TR
					elif bottom_is_floor and left_is_floor:
						atlas_coords = ATLAS_WALL_CORNER_BL
					elif bottom_is_floor and right_is_floor:
						atlas_coords = ATLAS_WALL_CORNER_BR
					# 2. Inner Corners (Concave / Diagonals)
					elif top_is_wall and left_is_wall and tl_diag_is_floor:
						atlas_coords = ATLAS_WALL_INNER_TL
					elif top_is_wall and right_is_wall and tr_diag_is_floor:
						atlas_coords = ATLAS_WALL_INNER_TR
					elif bottom_is_wall and left_is_wall and bl_diag_is_floor:
						atlas_coords = ATLAS_WALL_INNER_BL
					elif bottom_is_wall and right_is_wall and br_diag_is_floor:
						atlas_coords = ATLAS_WALL_INNER_BR
					# 3. Horizontal/Vertical Edges
					elif top_is_floor:
						atlas_coords = ATLAS_WALL_TOP
					elif bottom_is_floor:
						atlas_coords = ATLAS_WALL_BOTTOM
					elif left_is_floor:
						atlas_coords = ATLAS_WALL_LEFT
					elif right_is_floor:
						atlas_coords = ATLAS_WALL_RIGHT
					else:
						atlas_coords = ATLAS_WALL
						
					logical_grid[y][x] = TileType.WALL
				"O":
					logical_grid[y][x] = TileType.ROOF
					var r_roll = rng.randf()
					if r_roll < 0.01:
						atlas_coords = Vector2i(0, 1) # Roof Var 1
					elif r_roll < 0.03:
						atlas_coords = Vector2i(0, 2) # Roof Var 2
					else:
						atlas_coords = ATLAS_ROOF     # Default Roof
			
			# Lockdown: Temporarily turn non-entry '+' into walls if it's an elite room
			if elite_active and tile_char == "+":
				atlas_coords = ATLAS_WALL
				logical_grid[y][x] = TileType.WALL
				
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
			
			# Lógica de Muros Perimetrales: Coloca muros # con entradas +
			var is_wall = false
			if type.contains("T") and y == 0:
				if x == 7 or x == 8: tile = "+"
				else: is_wall = true
			if type.contains("B") and y == 15: 
				if x == 7 or x == 8: tile = "+"
				else: is_wall = true
			if type.contains("L") and x == 0:
				if y == 7 or y == 8: tile = "+"
				else: is_wall = true
			if type.contains("R") and x == 15:
				if y == 7 or y == 8: tile = "+"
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
	if not crab_scene or grid_pos == Vector2i.ZERO: return
	
	var wr = get_parent()
	var pattern = internal_state.get("saved_pattern", [])
	
	for y in range(CHUNK_SIZE):
		for x in range(CHUNK_SIZE):
			if logical_grid[y][x] == TileType.FLOOR:
				# Base group spawn probability
				if randf() < 0.006: 
					var enemy_id = "e_%d_%d_%d_%d" % [grid_pos.x, grid_pos.y, x, y]
					if WorldManager and WorldManager.session_killed_enemies.has(enemy_id): continue

					var roll = randf()
					var e
					
					if roll < 0.02: # 2% Elite con Arena (Lockdown)
						is_elite_room = true						
						e = _create_elite_instance()
						#trigger_lockdown() # Cerramos puertas
					elif roll < 0.05: # 3% Elite suelto (Sin lockdown)
						e = _create_elite_instance()
					else: # 85% Crab (Melee) - Replaces normal enemy
						e = crab_scene.instantiate()
						e.died.connect(_on_enemy_died)

					e.entity_id = enemy_id
					
					# Level calculation based on distance from 0,0
					# Level 1 + 1 level per 5 chunks of distance
					var dist_from_origin = grid_pos.length()
					e.level = 1 + int(floor(dist_from_origin / 5.0))
					
					# Added small random jitter to prevent perfect stacking at spawn
					var spawn_offset = Vector2(randf_range(-8, 8), randf_range(-8, 8))
					e.global_position = global_position + Vector2(x * TILE_SIZE + 8, y * TILE_SIZE + 8) + spawn_offset
					wr.add_child(e)

func _create_elite_instance() -> Node:
	var chosen = elite_scorpion_scene if randf() < 0.5 else elite_crab_scene
	var e = chosen.instantiate()
	e.died.connect(_on_elite_died)
	return e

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
	print("WorldChunk: TRIGGERING ELITE LOCKDOWN in chunk ", grid_pos)
	
	_generate_from_pattern()
	_generate_collisions()
	
	if is_elite_room:
		# Note: Elite is already spawned in initialize()
		print("WorldChunk: Elite Room sealed around existing enemy.")
	elif internal_state.get("is_boss_arena", false):
		print("WorldChunk: Boss Arena sealed. Ready for boss spawn logic.")
		if internal_state.get("sub_type") == "TL":
			_spawn_boss()


func _spawn_elite():
	var wr = get_parent()
	if not wr: return
	
	# Randomly select between the two available elites
	var chosen_scene = elite_scorpion_scene if randf() < 0.5 else elite_crab_scene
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

func _spawn_boss():
	var wr = get_parent()
	if not wr: return
	
	var boss = minotaur_scene.instantiate()
	# Spawn in the center of the 2x2 arena (boundary of the 4 chunks)
	boss.global_position = global_position + Vector2(256, 256) 
	boss.died.connect(_on_boss_died)
	wr.add_child(boss)
	print("WorldChunk: BOSS SPAWNED: ", boss.name)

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
