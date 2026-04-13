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
	],
	# 11. Boss Arena: Central open space for Boss combat.
	"room_max_arena": [
		"OOOOO#++++#OOOOO",
		"O#####....#####O",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"+..............+",
		"+..............+",
		"+..............+",
		"+..............+",
		"#..............#",
		"#..............#",
		"#..............#",
		"#..............#",
		"O#####....#####O",
		"OOOOO#++++#OOOOO"
	]
}

enum TileType { ROOF, FLOOR, WALL }

var grid_pos: Vector2i = Vector2i.ZERO
var map_layer: TileMapLayer
var static_body: StaticBody2D
var enemy_scene = preload("res://src/Enemies/EnemyBase.tscn")
var artifact_scene = preload("res://src/Items/ArtifactItem.tscn")
var boss_scene = preload("res://src/Enemies/BossSpider.tscn")

var is_boss_room: bool = false
var boss_active: bool = false
var boss_defeated_in_chunk: bool = false

# Logical Buffer
var logical_grid: Array = []
var internal_state: Dictionary = { "opened_chests": [] }

func get_state() -> Dictionary:
	internal_state["is_boss_room"] = is_boss_room
	internal_state["boss_defeated_in_chunk"] = boss_defeated_in_chunk
	return internal_state

func set_state(state: Dictionary) -> void:
	if state.has("opened_chests"):
		internal_state["opened_chests"] = state["opened_chests"]
	if state.has("is_boss_room"):
		is_boss_room = state["is_boss_room"]
	if state.has("boss_defeated_in_chunk"):
		boss_defeated_in_chunk = state["boss_defeated_in_chunk"]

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
	
	if is_boss_room:
		add_to_group("boss_rooms")
	
	seed(hash(Vector2(pos.x, pos.y)))
	
	_generate_from_pattern()
	_generate_collisions()
	
	if not is_boss_room:
		_spawn_enemies()
		_spawn_relic()

func _generate_from_pattern() -> void:
	
	var ts = map_layer.tile_set
	var source_id = 0
	if ts:
		source_id = ts.get_source_id(0)
		if source_id == -1: source_id = 0
		
	map_layer.clear()
	
	# Select Random Pattern
	var p_keys = ROOM_PATTERNS.keys()
	var p_name = p_keys[randi() % p_keys.size()]
	
	if is_boss_room:
		p_name = "room_max_arena"
		
	var pattern = ROOM_PATTERNS[p_name]
	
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
				".", "+":
					if is_boss_room and tile_char == "+":
						# Lockdown check will happen in a separate pass or here
						pass 
					
					atlas_coords = ATLAS_FLOOR
					logical_grid[y][x] = TileType.FLOOR
				"#":
					atlas_coords = ATLAS_WALL
					logical_grid[y][x] = TileType.WALL
				"O":
					atlas_coords = ATLAS_ROOF
					logical_grid[y][x] = TileType.ROOF
			
			# Lockdown: Temporarily turn non-entry '+' into walls if it's a boss room
			if boss_active and tile_char == "+":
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
	# Scan for floors
	var floors = []
	for y in range(CHUNK_SIZE):
		for x in range(CHUNK_SIZE):
			if logical_grid[y][x] == TileType.FLOOR:
				floors.append(Vector2(x * TILE_SIZE + 8, y * TILE_SIZE + 8))
	
	if floors.size() > 0:
		# Return a random floor tile for better variety than always top-left
		return global_position + floors[randi() % floors.size()]
		
	return global_position + Vector2(128, 128) # Fallback center

func find_closest_floor_pos(target_global: Vector2) -> Vector2:
	var local = target_global - global_position
	var gx = clamp(int(local.x / TILE_SIZE), 0, CHUNK_SIZE - 1)
	var gy = clamp(int(local.y / TILE_SIZE), 0, CHUNK_SIZE - 1)
	
	if logical_grid[gy][gx] == TileType.FLOOR:
		return target_global
		
	# Simple search for nearest floor tile in this chunk
	var best_pos = target_global
	var min_dist = 99999.0
	
	for y in range(CHUNK_SIZE):
		for x in range(CHUNK_SIZE):
			if logical_grid[y][x] == TileType.FLOOR:
				var fpos = global_position + Vector2(x * TILE_SIZE + 8, y * TILE_SIZE + 8)
				var d = target_global.distance_squared_to(fpos)
				if d < min_dist:
					min_dist = d
					best_pos = fpos
	return best_pos

func _spawn_enemies():
	if not enemy_scene or grid_pos == Vector2i.ZERO: return
	
	# Reference world_root for persistent placement
	var wr = get_parent() # Usually WorldRoot
	if not wr: return
	
	for y in range(CHUNK_SIZE):
		for x in range(CHUNK_SIZE):
			if logical_grid[y][x] == TileType.FLOOR:
				if randf() < 0.01:
					# Generate a Session-Unique ID including chunk and local pos
					var enemy_id = "e_%d_%d_%d_%d" % [grid_pos.x, grid_pos.y, x, y]
					
					# 1. Check if already killed this session globally
					if WorldManager and WorldManager.session_killed_enemies.has(enemy_id):
						continue
					
					# 2. Check if already alive in the world (to avoid duplicates on chunk re-entry)
					# This is handled by them staying in WorldRoot, but we add a check for safety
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
					
					# Adding to WorldRoot makes them "Citizens of the World"
					wr.add_child(e)

func _on_enemy_died(id: String):
	if WorldManager and not WorldManager.session_killed_enemies.has(id):
		WorldManager.session_killed_enemies.append(id)
		print("WorldManager: Tracked death of ", id)

func _spawn_relic():
	if not artifact_scene: return
	
	# Spawn SPECIFICALLY in the second chunk (1, 0) for testing
	if grid_pos == Vector2i(1, 0):
		var relic = artifact_scene.instantiate()
		relic.global_position = get_first_floor_pos() # SET POSITION!
		get_parent().add_child(relic)
		print("WorldChunk: TEST RELIC SPAWNED in second room (1,0) at ", relic.global_position)

func _process(_delta):
	if is_boss_room and not boss_active and not boss_defeated_in_chunk:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			var p = players[0]
			var diff = p.global_position - (global_position + Vector2(128, 128))
			if abs(diff.x) < 80 and abs(diff.y) < 80:
				trigger_lockdown()

func trigger_lockdown():
	if boss_active: return
	boss_active = true
	print("WorldChunk: TRIGGERING BOSS LOCKDOWN in chunk ", grid_pos)
	
	# Close the doors
	_generate_from_pattern()
	_generate_collisions()
	
	# Spawn the Boss
	_spawn_boss()

func _spawn_boss():
	if not boss_scene: return
	var wr = get_parent()
	if not wr: return
	
	var boss = boss_scene.instantiate()
	boss.global_position = global_position + Vector2(128, 128) # Center of chunk
	boss.died.connect(_on_boss_died)
	wr.add_child(boss)
	print("WorldChunk: BOSS LOCKDOWN ACTIVE in chunk ", grid_pos)

func _on_boss_died(_id):
	print("WorldChunk: BOSS DEFEATED - Opening exits!")
	if WorldManager:
		WorldManager.mark_boss_as_defeated()
	
	boss_active = false
	boss_defeated_in_chunk = true
	
	# Re-generate to restore exits
	_generate_from_pattern()
	_generate_collisions()
	
	# Maybe spawn an exit portal immediately after boss?
	# Or let WorldManager handle it.
