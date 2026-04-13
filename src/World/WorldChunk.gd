extends Node2D
class_name WorldChunk

var grid_pos: Vector2i = Vector2i.ZERO
var tile_size := 16

# 16x16 logical tilemap data
var map_data: Array = []
var static_body: StaticBody2D

# ═══════════════════════════════════════════════════════════════
# TILE DICTIONARY - Verified by visual inspection of every PNG
# ═══════════════════════════════════════════════════════════════
# VOID / ROOF (dark brown - unwalkable mass)
var tex_void = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0000.png")

# FLOOR (orange/sand - THE walkable surface)
var tex_floor = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0048.png")
var tex_floor_v1 = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0049.png")
var tex_floor_v2 = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0050.png")

# WALL FACE (grey vertical bricks - the "front" of a wall dropping into floor)
var tex_face_c = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0015.png")
var tex_face_l = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0014.png")
var tex_face_r = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0016.png")

# WALL TOP (grey cap on top of faces - the "roof edge" of a wall)
var tex_top_c = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0003.png")
var tex_top_l = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0002.png")
var tex_top_r = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0004.png")

# SIDE WALLS (vertical borders along east/west edges of rooms)
var tex_wall_w = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0026.png")
var tex_wall_e = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0027.png")

# BOTTOM EDGE (south boundary of a room - floor meets void below)
var tex_bot_c = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0005.png")
var tex_bot_l = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0017.png")
var tex_bot_r = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0006.png")

enum {
	TILE_VOID,
	TILE_FLOOR,
	TILE_FACE_C, TILE_FACE_L, TILE_FACE_R,
	TILE_TOP_C, TILE_TOP_L, TILE_TOP_R,
	TILE_WALL_W, TILE_WALL_E,
	TILE_BOT_C, TILE_BOT_L, TILE_BOT_R
}

func _ready():
	static_body = StaticBody2D.new()
	static_body.collision_layer = 1
	add_child(static_body)

func initialize(pos: Vector2i) -> void:
	grid_pos = pos
	position = Vector2(pos.x * 256.0, pos.y * 256.0)
	
	seed(hash(Vector2(pos.x, pos.y)))
	
	_generate_logical_grid()
	_build_collisions()
	
	queue_redraw()

# ═══════════════════════════════════════════════════════════════
# PASS 1: Carve geometry (VOID + FLOOR only)
# ═══════════════════════════════════════════════════════════════
func _generate_logical_grid() -> void:
	map_data.clear()
	
	# Fill everything with VOID
	for y in range(16):
		var row = []
		for x in range(16):
			row.append(TILE_VOID)
		map_data.append(row)
		
	# Carve central room
	var room_w = randi_range(6, 12)
	var room_h = randi_range(6, 12)
	var sx = 8 - (room_w / 2)
	var sy = 8 - (room_h / 2)
	
	for y in range(sy, sy + room_h):
		for x in range(sx, sx + room_w):
			if y >= 0 and y < 16 and x >= 0 and x < 16:
				map_data[y][x] = TILE_FLOOR
			
	# Carve connectors (2-wide corridors at center of each edge)
	for y in range(16):
		map_data[y][7] = TILE_FLOOR
		map_data[y][8] = TILE_FLOOR
	for x in range(16):
		map_data[7][x] = TILE_FLOOR
		map_data[8][x] = TILE_FLOOR
	
	# ═══════════════════════════════════════════════════════════
	# PASS 2: Apply wall architecture based on neighbor analysis
	# We work on a copy to avoid cascading mutations
	# ═══════════════════════════════════════════════════════════
	var result = map_data.duplicate(true)
	
	for y in range(16):
		for x in range(16):
			if map_data[y][x] != TILE_VOID:
				continue  # Only process VOID cells
			
			var n = _get(y - 1, x)  # North neighbor
			var s = _get(y + 1, x)  # South neighbor  
			var e = _get(y, x + 1)  # East neighbor
			var w = _get(y, x - 1)  # West neighbor
			
			var s_is_floor = (s == TILE_FLOOR)
			var n_is_floor = (n == TILE_FLOOR)
			var e_is_floor = (e == TILE_FLOOR)
			var w_is_floor = (w == TILE_FLOOR)
			
			# Priority 1: WALL FACE (void with floor directly south)
			if s_is_floor:
				if w_is_floor or (_get(y, x - 1) == TILE_VOID and _get(y + 1, x - 1) != TILE_FLOOR):
					# Left edge of wall face
					if not w_is_floor and not e_is_floor:
						result[y][x] = TILE_FACE_C
					elif w_is_floor:
						result[y][x] = TILE_FACE_C
					else:
						result[y][x] = TILE_FACE_C
				
				# Determine corner type
				var sw_floor = (_get(y + 1, x - 1) == TILE_FLOOR)
				var se_floor = (_get(y + 1, x + 1) == TILE_FLOOR)
				
				if not sw_floor and se_floor:
					result[y][x] = TILE_FACE_L  # Left corner of face
				elif sw_floor and not se_floor:
					result[y][x] = TILE_FACE_R  # Right corner of face
				else:
					result[y][x] = TILE_FACE_C  # Center face
				continue
			
			# Priority 2: BOTTOM EDGE (void with floor directly north)
			if n_is_floor:
				var nw_floor = (_get(y - 1, x - 1) == TILE_FLOOR)
				var ne_floor = (_get(y - 1, x + 1) == TILE_FLOOR)
				
				if not nw_floor and ne_floor:
					result[y][x] = TILE_BOT_L
				elif nw_floor and not ne_floor:
					result[y][x] = TILE_BOT_R
				else:
					result[y][x] = TILE_BOT_C
				continue
			
			# Priority 3: SIDE WALLS (void with floor to east or west)
			if e_is_floor and not w_is_floor:
				result[y][x] = TILE_WALL_W  # West boundary (floor is to the east)
				continue
			if w_is_floor and not e_is_floor:
				result[y][x] = TILE_WALL_E  # East boundary (floor is to the west)
				continue
	
	map_data = result
	
	# ═══════════════════════════════════════════════════════════
	# PASS 3: Add WALL TOPS above every WALL FACE
	# ═══════════════════════════════════════════════════════════
	var final = map_data.duplicate(true)
	
	for y in range(16):
		for x in range(16):
			if map_data[y][x] != TILE_VOID:
				continue
			
			var s = _get_final(y + 1, x, map_data)
			
			if s == TILE_FACE_L:
				final[y][x] = TILE_TOP_L
			elif s == TILE_FACE_R:
				final[y][x] = TILE_TOP_R
			elif s == TILE_FACE_C:
				final[y][x] = TILE_TOP_C
	
	map_data = final

# Safe getter that returns VOID for out-of-bounds
func _get(y: int, x: int) -> int:
	if y < 0 or y >= 16 or x < 0 or x >= 16:
		return TILE_VOID
	return map_data[y][x]

func _get_final(y: int, x: int, grid: Array) -> int:
	if y < 0 or y >= 16 or x < 0 or x >= 16:
		return TILE_VOID
	return grid[y][x]

# ═══════════════════════════════════════════════════════════════
# COLLISION GENERATION (RLE optimized)
# ═══════════════════════════════════════════════════════════════
func _build_collisions() -> void:
	for child in static_body.get_children():
		child.queue_free()
		
	for y in range(16):
		var start_x = -1
		for x in range(16):
			var is_solid = (map_data[y][x] != TILE_FLOOR)
			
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
	shape.size = Vector2(width_tiles * tile_size, tile_size)
	var col_node = CollisionShape2D.new()
	col_node.shape = shape
	col_node.position = Vector2(
		x1 * tile_size + (width_tiles * tile_size) / 2.0,
		y * tile_size + (tile_size / 2.0)
	)
	static_body.add_child(col_node)

# ═══════════════════════════════════════════════════════════════
# RENDERING
# ═══════════════════════════════════════════════════════════════
func _draw() -> void:
	for y in range(16):
		for x in range(16):
			var tile_id = map_data[y][x]
			var tex: Texture2D = null
			
			match tile_id:
				TILE_VOID:    tex = tex_void
				TILE_FLOOR:   
					# Slight variation on floors
					var h = hash(Vector2(grid_pos.x * 16 + x, grid_pos.y * 16 + y))
					if h % 10 == 0:
						tex = tex_floor_v1
					elif h % 10 == 1:
						tex = tex_floor_v2
					else:
						tex = tex_floor
				TILE_FACE_C:  tex = tex_face_c
				TILE_FACE_L:  tex = tex_face_l
				TILE_FACE_R:  tex = tex_face_r
				TILE_TOP_C:   tex = tex_top_c
				TILE_TOP_L:   tex = tex_top_l
				TILE_TOP_R:   tex = tex_top_r
				TILE_WALL_W:  tex = tex_wall_w
				TILE_WALL_E:  tex = tex_wall_e
				TILE_BOT_C:   tex = tex_bot_c
				TILE_BOT_L:   tex = tex_bot_l
				TILE_BOT_R:   tex = tex_bot_r
					
			if tex:
				draw_texture(tex, Vector2(x * tile_size, y * tile_size))
