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
const ROOM_PATTERNS : Dictionary = {
	# 1. La Arena Base: Un espacio de combate abierto y muy amplio.
	"open_arena": [
		"OOOOO#++++#OOOOO", "OOOOO#....#OOOOO", "OOOOO#....#OOOOO", "OOOOO#....#OOOOO",
		"OOOOO#....#OOOOO", "######....######", "+..............+", "+..............+",
		"+..............+", "+..............+", "######....######", "OOOOO#....#OOOOO",
		"OOOOO#....#OOOOO", "OOOOO#....#OOOOO", "OOOOO#....#OOOOO", "OOOOO#++++#OOOOO"
	],
	# 2. El Pilar Central: Te obliga a rodear, bloqueando la visión y los proyectiles por el centro.
	"central_pillar": [
		"OOOOO#++++#OOOOO", "OOOOO#....#OOOOO", "OOO###....###OOO", "OOO#........#OOO",
		"OOO#..####..#OOO", "####..#OO#..####", "+.....#OO#.....+", "+.....#OO#.....+",
		"+.....#OO#.....+", "+.....#OO#.....+", "####..#OO#..####", "OOO#..####..#OOO",
		"OOO#........#OOO", "OOO###....###OOO", "OOOOO#....#OOOOO", "OOOOO#++++#OOOOO"
	],
	# 3. El Diamante: Corta las esquinas, creando un área central en forma de rombo.
	"diamond_hub": [
		"OOOOO#++++#OOOOO", "OOOO##....##OOOO", "OOO##......##OOO", "OO##........##OO",
		"O##..........##O", "##............##", "+..............+", "+..............+",
		"+..............+", "+..............+", "##............##", "O##..........##O",
		"OO##........##OO", "OOO##......##OOO", "OOOO##....##OOOO", "OOOOO#++++#OOOOO"
	],
	# 4. El Foso Perimetral: Un vacío en el centro. Mucho espacio, pero cuidado con caerse.
	"moat_island": [
		"OOOOO#++++#OOOOO", "OOOOO#....#OOOOO", "OOO###....###OOO", "OOO#........#OOO",
		"OOO#.######.#OOO", "####.#OOOO#.####", "+....#OOOO#....+", "+....#OOOO#....+",
		"+....#OOOO#....+", "+....#OOOO#....+", "####.#OOOO#.####", "OOO#.#OOOO#.#OOO",
		"OOO#.######.#OOO", "OOO#........#OOO", "OOO###....###OOO", "OOOOO#++++#OOOOO"
	],
	# 5. Columnas Diagonales: Crea pasillos cruzados seguros y esquinas protegidas.
	"diagonal_pillars": [
		"OOOOO#++++#OOOOO", "OOOOO#....#OOOOO", "OOO###....###OOO", "OOO#..####..#OOO",
		"OOO#..#OO#..#OOO", "####..####..####", "+..............+", "+..............+",
		"+..............+", "+..............+", "####..####..####", "OOO#..#OO#..#OOO",
		"OOO#..####..#OOO", "OOO###....###OOO", "OOOOO#....#OOOOO", "OOOOO#++++#OOOOO"
	],
	# 6. La Cueva Orgánica: Bordes irregulares, pero las salidas mantienen su integridad matemática estricta.
	"organic_cave": [
		"OOOOO#++++#OOOOO", "OOOOO#....#OOOOO", "OO####.....###OO", "O##..........##O",
		"##...##..#....##", "#...##O##.#....#", "+...#OOO###....+", "+...#OOOOO#....+",
		"+...#OOOOO#....+", "+...##OOO##....+", "##...###O##...##", "O##....###...##O",
		"OO##........##OO", "OOO###....###OOO", "OOOOO#....#OOOOO", "OOOOO#++++#OOOOO"
	],
	# 7. El Cuello de Botella: Se estrecha a 4 tiles justos antes de entrar a las salas centrales.
	"choke_points": [
		"OOOOO#++++#OOOOO", "OOOOO#....#OOOOO", "OOOOO#....#OOOOO", "OOOO##....##OOOO",
		"OOO##......##OOO", "####........####", "+..............+", "+..............+",
		"+..............+", "+..............+", "####........####", "OOO##......##OOO",
		"OOOO##....##OOOO", "OOOOO#....#OOOOO", "OOOOO#....#OOOOO", "OOOOO#++++#OOOOO"
	],
	# 8. Muro de Bloqueo Central: Cubierta pesada justo en medio del cruce de disparos.
	"cross_blockade": [
		"OOOOO#++++#OOOOO", "OOOOO#....#OOOOO", "OOOOO#....#OOOOO", "OOOOO#....#OOOOO",
		"OOOOO#....#OOOOO", "######....######", "+......##......+", "+......##......+",
		"+......##......+", "+......##......+", "######....######", "OOOOO#....#OOOOO",
		"OOOOO#....#OOOOO", "OOOOO#....#OOOOO", "OOOOO#....#OOOOO", "OOOOO#++++#OOOOO"
	],
	# 9. El Bloque Desfasado: Diseño asimétrico para romper la repetición visual.
	"offset_block": [
		"OOOOO#++++#OOOOO", "OOOOO#....#OOOOO", "OOO###....#OOOOO", "OOO#......#OOOOO",
		"OOO#.#####OOOOOO", "####.#OOO#######", "+....#OOO#.....+", "+....#OOO#.....+",
		"+....#OOO#.....+", "+....#OOO#.....+", "######OOO#.#####", "OOOOO#####.#OOOO",
		"OOOOO#.....#OOOO", "OOOOO#...###OOOO", "OOOOO#....#OOOOO", "OOOOO#++++#OOOOO"
	],
	# 10. La Gran Sala: Empuja los muros del vacío hacia los bordes absolutos de la cuadrícula de 16x16.
	"huge_open_area": [
		"OOOOO#++++#OOOOO", "OOOO##....##OOOO", "OO###......###OO", "O##..........##O",
		"##............##", "#..............#", "+..............+", "+..............+",
		"+..............+", "+..............+", "#..............#", "##............##",
		"O##..........##O", "OO###......###OO", "OOOO##....##OOOO", "OOOOO#++++#OOOOO"
	]
}

enum TileType { ROOF, FLOOR, WALL }

var grid_pos: Vector2i = Vector2i.ZERO
var map_layer: TileMapLayer
var static_body: StaticBody2D
var enemy_scene = preload("res://src/Enemies/EnemyBase.tscn")

# Logical Buffer
var logical_grid: Array = []

func _ready():
	_setup_layer()
	_setup_physics()

func _setup_layer():
	if has_node("TileMapLayer"):
		map_layer = $TileMapLayer
	else:
		map_layer = TileMapLayer.new()
		map_layer.name = "TileMapLayer"
		add_child(map_layer)
	
	map_layer.z_index = -10 # Ensure floor is below characters

func _setup_physics():
	if has_node("StaticBody2D"):
		static_body = $StaticBody2D
	else:
		static_body = StaticBody2D.new()
		static_body.name = "StaticBody2D"
		static_body.collision_layer = 1
		add_child(static_body)

func initialize(pos: Vector2i) -> void:
	grid_pos = pos
	position = Vector2(pos.x * 256.0, pos.y * 256.0)
	
	seed(hash(Vector2(pos.x, pos.y)))
	
	_generate_from_pattern()
	_generate_collisions()
	_spawn_enemies()

func _generate_from_pattern() -> void:
	if map_layer == null: return
	
	var ts = map_layer.tile_set
	var source_id = 0
	if ts:
		source_id = ts.get_source_id(0)
		if source_id == -1: source_id = 0
		
	map_layer.clear()
	
	# Select Random Pattern
	var keys = ROOM_PATTERNS.keys()
	var pattern_key = keys[randi() % keys.size()]
	var pattern = ROOM_PATTERNS[pattern_key]
	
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
			var char = row_str[x]
			var cell_pos = Vector2i(x, y)
			var atlas_coords = ATLAS_ROOF
			
			match char:
				".", "+":
					atlas_coords = ATLAS_FLOOR
					logical_grid[y][x] = TileType.FLOOR
				"#":
					atlas_coords = ATLAS_WALL
					logical_grid[y][x] = TileType.WALL
				"O":
					atlas_coords = ATLAS_ROOF
					logical_grid[y][x] = TileType.ROOF
			
			map_layer.set_cell(cell_pos, source_id, atlas_coords)

func _generate_collisions():
	for child in static_body.get_children():
		child.queue_free()
		
	for y in range(CHUNK_SIZE):
		var start_x = -1
		for x in range(CHUNK_SIZE):
			var is_solid = (logical_grid[y][x] != TileType.FLOOR)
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
	for y in range(CHUNK_SIZE):
		for x in range(CHUNK_SIZE):
			if logical_grid[y][x] == TileType.FLOOR:
				return global_position + Vector2(x * TILE_SIZE + 8, y * TILE_SIZE + 8)
	return global_position + Vector2(128, 128) # Fallback center

func _spawn_enemies():
	if not enemy_scene or grid_pos == Vector2i.ZERO: return
	
	var world_root = get_parent() # Usually WorldRoot
	
	for y in range(CHUNK_SIZE):
		for x in range(CHUNK_SIZE):
			if logical_grid[y][x] == TileType.FLOOR:
				if randf() < 0.01:
					var e = enemy_scene.instantiate()
					# Set position relative to the world, not the chunk
					e.global_position = global_position + Vector2(x * TILE_SIZE + 8, y * TILE_SIZE + 8)
					if world_root:
						world_root.add_child(e)
					else:
						add_child(e)
