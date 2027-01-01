extends Node2D
class_name WorldChunk

## GRID CONFIGURATION
const CHUNK_SIZE = 16
const TILE_SIZE = 16

@export var biome: Biome

enum TileType { ROOF, FLOOR, WALL, ENTRY, FACADE, SHADOW }

var grid_pos: Vector2i = Vector2i.ZERO
var map_layer: TileMapLayer
var static_body: StaticBody2D
const DUNGEON: Biome = preload("res://src/World/Biomes/DungeonBiome.tres")
const GRASS_EDGE := "res://src/Assets/World/town/edge.png"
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
var _chunk_rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Logical Buffer
var logical_grid: Array = []
var _scenery: Array[Scenery] = []
var _stone_layer: TileMapLayer # Dungeon walls at the edge of open country
var _wall_tops: Array[WallTop] = []
var _houses: Array[House] = []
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
	if state.has("is_boss_arena"):
		internal_state["is_boss_arena"] = state["is_boss_arena"]
	if state.has("sub_type"):
		internal_state["sub_type"] = state["sub_type"]
	if state.has("arena_id"):
		internal_state["arena_id"] = state["arena_id"]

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
	map_layer.z_index = -10 # The ground is under everything; the rest is sorted by depth
	y_sort_enabled = true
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
	_chunk_rng.seed = hash(Vector3(pos.x, pos.y, WorldManager.world_seed))

	rebuild()

	if internal_state.get("is_boss_arena", false):
		print("WorldChunk: Boss Arena [%s] created at %s" % [internal_state.get("sub_type"), pos])
		return

	_spawn_enemies()
	_spawn_decorations()
	_spawn_scenery()
	_overgrow_doorways()

## Redraws tiles and collisions, e.g. after a boss arena seals or opens.
func rebuild() -> void:
	_paint_tiles()
	_generate_collisions()
	_build_houses()

func _cell_center(x: int, y: int) -> Vector2:
	return Vector2(x * TILE_SIZE + 8, y * TILE_SIZE + 8)

func _spawn_decorations() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WorldManager.world_seed, grid_pos.x, grid_pos.y, "deco"])

	# Crates and barrels stand in small groups along the walls
	var spots: Array[Vector2i] = []
	for y in range(2, CHUNK_SIZE - 2):
		for x in range(2, CHUNK_SIZE - 2):
			if not _open(x, y) or not _open(x, y - 1):
				continue
			if not _open(x - 1, y) or not _open(x + 1, y) or not _open(x, y - 2) or not _open(x, y + 1):
				spots.append(Vector2i(x, y))
	var taken: Dictionary = {}
	if not spots.is_empty() and grid_pos != Vector2i.ZERO:
		for group in rng.randi_range(0, biome.crate_groups):
			var anchor: Vector2i = spots[rng.randi() % spots.size()]
			var amount := rng.randi_range(1, 4)
			for spot in spots:
				if amount > 0 and not taken.has(spot) and (spot - anchor).length_squared() <= 2:
					taken[spot] = true
					amount -= 1
	for spot: Vector2i in taken:
		var kind := rng.randi()
		var jitter := Vector2(rng.randi_range(-1, 1), rng.randi_range(-1, 1))
		var deco_id := "deco_%d_%d" % [spot.x, spot.y]
		if internal_state["broken_decorations"].has(deco_id):
			continue
		var obj: BreakableObject = breakable_scene.instantiate()
		obj.kind = kind
		obj.position = _cell_center(spot.x, spot.y) + jitter
		obj.broken.connect(_on_decoration_broken.bind(deco_id))
		add_child(obj)

	if not biome.torches:
		return
	# Torches on wall faces, never closer than three cells on the same row
	for y in range(1, CHUNK_SIZE - 1):
		var last_x := -3
		for x in range(1, CHUNK_SIZE - 1):
			if logical_grid[y][x] == TileType.FACADE and x - last_x >= 3 and rng.randf() < 0.14:
				var torch := torch_scene.instantiate()
				torch.position = _cell_center(x, y)
				add_child(torch)
				last_x = x

## Trees stand in loose woods, rocks and bushes between them. Two cells apart, so there is always a way through.
func _spawn_scenery() -> void:
	if biome.scenery_dir == "":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([WorldManager.world_seed, grid_pos.x, grid_pos.y, "scenery"])
	var town := _is_town()
	if town:
		_furnish_town(rng)
		_overgrow_edges()
	for gy in range(1, CHUNK_SIZE, 3):
		for gx in range(1, CHUNK_SIZE, 3):
			var x := gx + rng.randi_range(0, 1)
			var y := gy + rng.randi_range(0, 1)
			var woods := WorldManager.layout.patch(grid_pos, x, y, 1)
			if town:
				woods = -1.0
			var roll := rng.randf()
			var kind := ""
			if roll < 0.06 + maxf(0.0, woods) * 0.65:
				kind = Scenery.pick("dead" if town else "woods", rng)
			elif roll > 0.86:
				kind = Scenery.pick("rubble" if town else "open", rng)
			var mirrored := rng.randf() < 0.5
			var nudge := Vector2(rng.randi_range(-3, 3), rng.randi_range(-3, 3))
			if kind == "" or not _clear_around(x, y) or (town and (WorldManager.layout.is_street(grid_pos, x, y) or _on_a_lot(x, y))):
				continue
			_place(kind, _cell_center(x, y) + nudge, mirrored)

func _place(kind: String, at: Vector2, mirrored: bool = false) -> void:
	var thing := Scenery.new()
	thing.setup(kind, biome.scenery_dir, mirrored)
	thing.position = at - Vector2(0, thing.lift)
	add_child(thing)
	_scenery.append(thing)

# --- Towns ---

func _is_town() -> bool:
	return WorldManager.layout.place_of(grid_pos) == DungeonLayout.Place.TOWN

func _build_houses() -> void:
	for house in _houses:
		house.queue_free()
	_houses.clear()
	if not _is_town():
		return
	for plan: Dictionary in WorldManager.layout.town_plan(grid_pos)["houses"]:
		var house := House.new()
		house.setup(plan["rect"], plan["kind"], biome.scenery_dir, hash([WorldManager.world_seed, grid_pos, plan["rect"].position]))
		add_child(house)
		_houses.append(house)

## Grass from the fields next door creeps over the edge of the town.
func _overgrow_edges() -> void:
	for turn in 4:
		var side: Vector2i = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][turn]
		if WorldManager.layout.place_of(grid_pos + side) != DungeonLayout.Place.FIELDS:
			continue
		_lay_grass([Vector2.ZERO, Vector2(256, 0), Vector2(256, 256), Vector2(0, 256)][turn], turn * PI / 2.0, 0.0, 256.0)

## A ragged fringe of grass. It grows to the left of the line that starts at `at` and runs along `angle`.
func _lay_grass(at: Vector2, angle: float, from: float, length: float) -> void:
	var grass := Sprite2D.new()
	grass.texture = load(GRASS_EDGE)
	grass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	grass.centered = false
	grass.region_enabled = true
	grass.region_rect = Rect2(from * 2.0, 0, length * 2.0, 40)
	grass.scale = Vector2(0.5, 0.5)
	grass.rotation = angle
	grass.position = at
	grass.z_index = -9
	add_child(grass)

## Where a doorway of the dungeon opens onto the land, grass creeps in over its last stones.
func _overgrow_doorways() -> void:
	var layout := WorldManager.layout
	if not layout.is_open_country(grid_pos):
		return
	for side: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		if layout.is_open_country(grid_pos + side):
			continue
		var door := layout.doorway(grid_pos + side if side in [Vector2i.UP, Vector2i.LEFT] else grid_pos, side.y != 0)
		if door.y == 0:
			continue
		var first := float(door.x * TILE_SIZE)
		var last := float((door.x + door.y) * TILE_SIZE)
		if side.x != 0:
			first += TILE_SIZE # The first cell is the face of the wall above the doorway
		match side:
			Vector2i.UP: _lay_grass(Vector2(last, 16), PI, first, last - first)
			Vector2i.RIGHT: _lay_grass(Vector2(240, last), -PI / 2.0, first, last - first)
			Vector2i.DOWN: _lay_grass(Vector2(first, 240), 0.0, first, last - first)
			Vector2i.LEFT: _lay_grass(Vector2(16, first), PI / 2.0, first, last - first)

func _on_a_lot(x: int, y: int) -> bool:
	var plan := WorldManager.layout.town_plan(grid_pos)
	for lot: Rect2i in plan["graves"] + plan["yards"]:
		if lot.grow(1).has_point(Vector2i(x, y)):
			return true
	return false

## Graveyards, wells and carts on the lots without a house, and lamps along the street.
func _furnish_town(rng: RandomNumberGenerator) -> void:
	var plan := WorldManager.layout.town_plan(grid_pos)
	for lot: Rect2i in plan["graves"]:
		# Fence along the back, open to the street
		for x in range(lot.position.x, lot.end.x):
			if rng.randf() < 0.8:
				_place("fence_iron", _cell_center(x, lot.position.y - 1) + Vector2(0, 4))
		for y in range(lot.position.y, lot.end.y, 2):
			for x in range(lot.position.x, lot.end.x, 2):
				var spot := _cell_center(x, y) + Vector2(rng.randi_range(-1, 5), rng.randi_range(4, 8))
				if rng.randf() < 0.8:
					_place("grave_cross" if rng.randf() < 0.35 else "grave_stone", spot)
	for lot: Rect2i in plan["yards"]:
		for x in range(lot.position.x, lot.end.x):
			if rng.randf() < 0.7:
				_place("fence_wood", _cell_center(x, lot.position.y - 1) + Vector2(0, 4))
		var middle := Vector2(lot.position * TILE_SIZE) + Vector2(lot.size * TILE_SIZE) / 2.0
		_place(["well", "cart", "tree_dead"][rng.randi() % 3], middle + Vector2(rng.randi_range(-8, 8), 6), rng.randf() < 0.5)
		if rng.randf() < 0.6:
			_place("rock_small", middle + Vector2(-20 if rng.randf() < 0.5 else 20, 14))
	if rng.randf() < 0.6:
		var south := WorldManager.layout._street_x(grid_pos.x)
		var y := WorldManager.layout._street_y(grid_pos.y) + 3
		var x := south.x + south.y - 1
		if _open(x, y) and _open(x, y - 1):
			_place("lamp_lit" if rng.randf() < 0.5 else "lamp", _cell_center(x, y) + Vector2(5, 0))

func _clear_around(x: int, y: int) -> bool:
	for dy in range(-2, 2):
		for dx in range(-1, 2):
			if not _open(x + dx, y + dy):
				return false
	return true

## A tree fades while the hero is hidden behind it.
func fade_scenery(hero: Vector2) -> void:
	for thing in _scenery:
		var away := hero - thing.global_position
		var hides := away.y < 0.0 and away.y > -34.0 and absf(away.x) < 14.0 and thing.texture.get_height() > 30
		thing.self_modulate.a = move_toward(thing.self_modulate.a, 0.5 if hides else 1.0, 0.08)

func _on_decoration_broken(id: String):
	if not internal_state["broken_decorations"].has(id):
		internal_state["broken_decorations"].append(id)

func _open(x: int, y: int) -> bool:
	return WorldManager.layout.is_floor(grid_pos, x, y)

## Ready for the tiles of a biome, each cell made of two by two quarter tiles.
func _dress_layer(layer: TileMapLayer, look: Biome) -> void:
	layer.tile_set = Biome.quarter_tileset(look.tileset)
	layer.scale = Vector2.ONE * (TILE_SIZE / 2.0) / float(layer.tile_set.tile_size.x)

func _paint_tiles() -> void:
	if biome and biome.tileset:
		_dress_layer(map_layer, biome)
	if biome != DUNGEON and _stone_layer == null:
		_stone_layer = TileMapLayer.new()
		_stone_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_stone_layer.z_index = -10
		add_child(_stone_layer)
		_dress_layer(_stone_layer, DUNGEON)
	for top in _wall_tops:
		top.queue_free()
	_wall_tops.clear()

	logical_grid.clear()
	for y in range(CHUNK_SIZE):
		var row: Array = []
		for x in range(CHUNK_SIZE):
			row.append(_classify(x, y))
		logical_grid.append(row)

	# Each cell seeds its own rolls, so repainting never changes the look of a tile
	var rng := RandomNumberGenerator.new()
	var base_seed := hash([grid_pos.x, grid_pos.y])
	for y in range(CHUNK_SIZE):
		var tops: WallTop = null
		for x in range(CHUNK_SIZE):
			rng.seed = base_seed + y * CHUNK_SIZE + x
			var type: int = logical_grid[y][x]
			var solid := type == TileType.WALL or type == TileType.ROOF
			var look := biome
			var layer := map_layer
			# A wall face is part of the wall above it
			if biome != DUNGEON and WorldManager.layout.is_dungeon_stone(grid_pos, x, y - 1 if type == TileType.FACADE else y):
				look = DUNGEON
				layer = _stone_layer
			var tile := Vector2i.ZERO
			if type == TileType.ROOF:
				var roll := rng.randf()
				tile = look.atlas_roof_var1 if roll < 0.01 else (look.atlas_roof_var2 if roll < 0.03 else look.atlas_roof)
			elif not solid:
				tile = look.get_floor_tile(_open, x, y, type, rng, WorldManager.layout.patch(grid_pos, x, y, 0) if look.scenery_dir != "" else 0.0)
			# The upper edge, and the inner corners it runs into
			var is_top := solid and (_open(x, y - 1) or (_open(x - 1, y - 1) and not _open(x - 1, y)) or (_open(x + 1, y - 1) and not _open(x + 1, y)))
			if is_top and tops == null:
				tops = WallTop.new(y)
				add_child(tops)
				_wall_tops.append(tops)
			for qy in 2:
				for qx in 2:
					if type == TileType.WALL:
						tile = look.get_wall_quarter(_open, x, y, qx * 2 - 1, qy * 2 - 1, rng)
					var quarter := Vector2i(x * 2 + qx, y * 2 + qy)
					var atlas := tile * 2 + Vector2i(qx, qy)
					layer.set_cell(quarter, 0, atlas)
					if is_top:
						var size: Vector2i = layer.tile_set.tile_size
						tops.add((layer.tile_set.get_source(0) as TileSetAtlasSource).texture, quarter, Rect2(atlas * size, size))

func _classify(x: int, y: int) -> int:
	if not _open(x, y):
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if _open(x + dx, y + dy):
					return TileType.WALL
		return TileType.ROOF
	if not _open(x, y - 1) and _open(x, y + 1):
		return TileType.FACADE
	if not _open(x, y - 2) or not _open(x + 1, y):
		return TileType.SHADOW
	if x == 0 or y == 0 or x == CHUNK_SIZE - 1 or y == CHUNK_SIZE - 1:
		return TileType.ENTRY
	return TileType.FLOOR

func _generate_collisions():
	if not static_body: return
	
	# Clear old collisions (Crucial for lockdown lift)
	for child in static_body.get_children():
		child.queue_free()
		
	for y in range(CHUNK_SIZE):
		var start_x_solid = -1
		var start_x_facade = -1
		
		for x in range(CHUNK_SIZE):
			var type = logical_grid[y][x]
			var is_solid = (type == TileType.WALL or type == TileType.ROOF)
			var is_facade = (type == TileType.FACADE)
			
			# SOLID COLLISION GROUPING
			if start_x_solid != -1 and (not is_solid or _open(x, y - 1) != _open(start_x_solid, y - 1)):
				_add_collision_rect(start_x_solid, x - 1, y)
				start_x_solid = -1
			if is_solid and start_x_solid == -1:
				start_x_solid = x
			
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
	var recess := WallTop.RECESS if _open(x1, y - 1) else 0.0 # Room to pass behind the edge of the wall
	shape.size = Vector2(width_tiles * TILE_SIZE, TILE_SIZE - recess)
	var col_node = CollisionShape2D.new()
	col_node.shape = shape
	col_node.position = Vector2(x1 * TILE_SIZE + (width_tiles * TILE_SIZE) / 2.0, y * TILE_SIZE + (TILE_SIZE + recess) / 2.0)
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

func _spawn_enemies():
	if grid_pos == Vector2i.ZERO: return
	if internal_state.get("enemies_spawned", false): return
	
	internal_state["enemies_spawned"] = true
	
	var wr = get_parent()
	
	for y in range(CHUNK_SIZE):
		for x in range(CHUNK_SIZE):
			if logical_grid[y][x] == TileType.FLOOR:
				# Base group spawn probability
				if _chunk_rng.randf() < biome.enemy_chance:
					# Every foe rolls its own dice, so the others stay the same once he is dead
					var enemy_id = "e_%d_%d_%d_%d" % [grid_pos.x, grid_pos.y, x, y]
					var dice := RandomNumberGenerator.new()
					dice.seed = hash([WorldManager.world_seed, enemy_id])
					if WorldManager and WorldManager.session_killed_enemies.has(enemy_id): continue

					var roll = dice.randf()
					var e = null
					
					var is_elite = roll < 0.12
					if is_elite: # 12% Elite
						if biome and biome.elite_enemy_scenes.size() > 0:
							var scene = biome.elite_enemy_scenes[dice.randi() % biome.elite_enemy_scenes.size()]
							e = scene.instantiate()
						else:
							e = Instantiate.EliteScorpion() if dice.randf() < 0.5 else Instantiate.EliteCrab()
						e.died.connect(_on_elite_died)
					else: # 88% Basic
						if biome and biome.basic_enemy_scenes.size() > 0:
							var scene = biome.basic_enemy_scenes[dice.randi() % biome.basic_enemy_scenes.size()]
							e = scene.instantiate()
						else:
							e = Instantiate.Crab()
						e.died.connect(_on_enemy_died)

					e.entity_id = enemy_id
					
					e.level = _enemy_level(dice)
					
					# Added small random jitter to prevent perfect stacking at spawn
					var spawn_offset = Vector2(dice.randf_range(-8, 8), dice.randf_range(-8, 8))
					e.global_position = global_position + Vector2(x * TILE_SIZE + 8, y * TILE_SIZE + 8) + spawn_offset
					wr.add_child(e)

## Foes keep pace with the hero and get tougher the deeper you go.
func _enemy_level(dice: RandomNumberGenerator) -> int:
	var hero := get_tree().get_first_node_in_group("player") as PlayerBase
	var hero_level := hero.level if hero else 1
	return maxi(1, hero_level + int(grid_pos.length() / 5.0) - (1 if dice.randf() < 0.3 else 0))

func _on_enemy_died(id: String):
	if WorldManager:
		WorldManager.notify_enemy_death(id)

func _process(_delta):
	if not _scenery.is_empty():
		var hero := get_tree().get_first_node_in_group("player") as Node2D
		if hero:
			fade_scenery(hero.global_position)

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
	
	WorldManager.layout.sealed[grid_pos] = true
	WorldManager.rebuild_around(grid_pos)
	
	if internal_state.get("is_boss_arena", false):
		print("WorldChunk: Boss Arena sealed. Ready for boss spawn logic.")
		if internal_state.get("sub_type") == "TL":
			AudioManager.play("gate")
			AudioManager.play("roar")
			AudioManager.play_music("boss")
			_spawn_boss()



# Elite Spawning handled within _spawn_enemies()

func _on_elite_died(id):
	if WorldManager:
		WorldManager.notify_enemy_death(id)
		WorldManager.mark_elite_as_defeated()
	
	elite_defeated_in_chunk = true
	can_despawn = true

func _spawn_boss():
	var wr = get_parent()
	if not wr: return
	
	var boss = null
	if biome and biome.boss_scene:
		boss = biome.boss_scene.instantiate()
		boss.level = _boss_level()
	else:
		boss = Instantiate.Minotaur(_boss_level())
		
	# Spawn in the center of the 2x2 arena (boundary of the 4 chunks)
	boss.global_position = global_position + Vector2(256, 256) 
	boss.died.connect(_on_boss_died)
	wr.add_child(boss)
	print("WorldChunk: BOSS SPAWNED: ", boss.name)
	
	# Add Arena Light
	_add_boss_arena_light(wr, boss.global_position)

func _boss_level() -> int:
	var hero := get_tree().get_first_node_in_group("player") as PlayerBase
	return (hero.level if hero else 1) + 1 + WorldManager.bosses_slain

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
	
	# Open every chunk of the arena
	if internal_state.has("arena_id") and WorldManager:
		WorldManager.clear_boss_arena_lockdown(internal_state["arena_id"])
