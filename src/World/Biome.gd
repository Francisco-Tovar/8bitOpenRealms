extends Resource
class_name Biome

@export_category("Base Config")
@export var tileset: TileSet = null
@export var display_name: String = "Deep Realms"
@export var ambient: Color = Color(0.46, 0.42, 0.48) # Light level of the whole place
@export var music: String = "dungeon" # Key in AudioManager.TRACKS
@export var torches: bool = true
@export var crate_groups: int = 3 # At most this many groups of crates per room
@export var scenery_dir: String = "" # Folder with trees, rocks and bushes; empty = none (see Scenery.gd)
@export var atlas_ground: Array[Vector2i] = [] # Extra plain ground, mixed at random
@export var atlas_ground_bare: Array[Vector2i] = []
@export var atlas_ground_lush: Array[Vector2i] = []

@export_category("Tileset Atlas")
@export_group("Roofs")
@export var atlas_roof: Vector2i = Vector2i(0, 0)
@export var atlas_roof_var1: Vector2i = Vector2i(0, 1)
@export var atlas_roof_var2: Vector2i = Vector2i(0, 2)

@export_group("Floors")
@export var atlas_floor: Vector2i = Vector2i(0, 4)
@export var atlas_floor_var1: Vector2i = Vector2i(1, 4)
@export var atlas_floor_var2: Vector2i = Vector2i(6, 3)

@export_group("Walls")
@export var atlas_wall: Vector2i = Vector2i(4, 3)
@export var atlas_wall_top: Vector2i = Vector2i(2, 2)
@export var atlas_wall_bottom: Vector2i = Vector2i(2, 0)
@export var atlas_wall_left: Vector2i = Vector2i(3, 1)
@export var atlas_wall_right: Vector2i = Vector2i(1, 1)

@export_group("Outer Corners")
@export var atlas_wall_corner_tl: Vector2i = Vector2i(4, 0)
@export var atlas_wall_corner_tr: Vector2i = Vector2i(5, 0)
@export var atlas_wall_corner_bl: Vector2i = Vector2i(4, 1)
@export var atlas_wall_corner_br: Vector2i = Vector2i(5, 1)

@export_group("Inner Corners")
@export var atlas_wall_inner_tl: Vector2i = Vector2i(3, 2)
@export var atlas_wall_inner_tr: Vector2i = Vector2i(1, 2)
@export var atlas_wall_inner_bl: Vector2i = Vector2i(3, 0)
@export var atlas_wall_inner_br: Vector2i = Vector2i(1, 0)

@export_category("Shadows")
@export var atlas_shadow: Vector2i = Vector2i(5, 4)
@export var atlas_shadow_plain: Vector2i = Vector2i(2, 4)
@export var atlas_shadow_detail: Vector2i = Vector2i(3, 4)
@export var atlas_shadow_corner: Vector2i = Vector2i(4, 4)
@export var atlas_shadow_std: Vector2i = Vector2i(1, 5)
@export var atlas_shadow_var: Vector2i = Vector2i(2, 5)

@export_category("Facades")
@export var atlas_facade_l_corner: Vector2i = Vector2i(9, 4)
@export var atlas_facade_r_corner: Vector2i = Vector2i(11, 4)
@export var atlas_wall_alt_brick: Vector2i = Vector2i(2, 1)
@export var atlas_wall_grate: Vector2i = Vector2i(4, 2)
@export var atlas_facade_flag: Vector2i = Vector2i(5, 2)

@export_category("Enemies")
@export var enemy_chance: float = 0.02 # Per free cell
@export var basic_enemy_scenes: Array[PackedScene] = []
@export var elite_enemy_scenes: Array[PackedScene] = []
@export var boss_scene: PackedScene = null

@export_category("Loot Tables")
@export var normal_loot_table: Array[LootEntry] = []
@export var elite_loot_table: Array[LootEntry] = []
@export var boss_loot_table: Array[LootEntry] = []

static var _half_sets: Dictionary = {}

## The same atlas cut into quarter tiles, so a wall cell can combine edges and corners freely.
static func quarter_tileset(source: TileSet) -> TileSet:
	if not _half_sets.has(source):
		var src: TileSetAtlasSource = source.get_source(source.get_source_id(0))
		var atlas := TileSetAtlasSource.new()
		atlas.texture = src.texture
		atlas.texture_region_size = src.texture_region_size / 2
		var grid := Vector2i(src.texture.get_size()) / atlas.texture_region_size
		for y in grid.y:
			for x in grid.x:
				atlas.create_tile(Vector2i(x, y))
		var ts := TileSet.new()
		ts.tile_size = atlas.texture_region_size
		ts.add_source(atlas, 0)
		_half_sets[source] = ts
	return _half_sets[source]

## Whole-tile atlas position for a floor cell. `open` tells whether a cell is walkable.
func get_floor_tile(open: Callable, x: int, y: int, type: int, rng: RandomNumberGenerator, patch: float = 0.0) -> Vector2i:
	var roll := rng.randf()
	if type == WorldChunk.TileType.FACADE:
		if open.call(x - 1, y) and open.call(x - 1, y - 1):
			return atlas_facade_l_corner
		if open.call(x + 1, y) and open.call(x + 1, y - 1):
			return atlas_facade_r_corner
		if roll < 0.01: return atlas_facade_flag
		if roll < 0.06: return atlas_wall_alt_brick
		if roll < 0.07: return atlas_wall_grate
		return atlas_wall

	# Contact shadows below a wall face and to the left of a wall
	var east_wall: bool = not open.call(x + 1, y)
	var wall_two_up: bool = not open.call(x, y - 2)
	if wall_two_up and open.call(x, y - 1):
		if east_wall and not open.call(x + 1, y - 1):
			return atlas_shadow_corner
		return atlas_shadow_detail if roll < 0.05 else atlas_shadow_plain
	if east_wall:
		if open.call(x + 1, y + 1):
			return atlas_shadow
		return atlas_shadow_var if roll < 0.10 else atlas_shadow_std

	if not atlas_ground.is_empty():
		# Soft borders: near the edge of a patch both kinds of ground mix
		var here := patch + rng.randf_range(-0.15, 0.15)
		var kinds := atlas_ground_bare if here < -0.45 else (atlas_ground_lush if here > 0.4 else atlas_ground)
		return kinds[rng.randi() % kinds.size()]
	if roll < 0.03: return atlas_floor_var1
	if roll < 0.04: return atlas_floor_var2
	return atlas_floor

## Whole-tile atlas position for one quarter of a wall cell; (sx, sy) is the outward corner of
## that quarter, e.g. (-1, -1) for top left. Handles every neighbour combination.
func get_wall_quarter(open: Callable, x: int, y: int, sx: int, sy: int, rng: RandomNumberGenerator) -> Vector2i:
	var side: bool = open.call(x + sx, y)
	var end: bool = open.call(x, y + sy)
	var left := sx < 0
	var top := sy < 0
	if side and end:
		if top: return atlas_wall_corner_tl if left else atlas_wall_corner_tr
		return atlas_wall_corner_bl if left else atlas_wall_corner_br
	if side:
		return atlas_wall_left if left else atlas_wall_right
	if end:
		return atlas_wall_top if top else atlas_wall_bottom
	if open.call(x + sx, y + sy):
		if top: return atlas_wall_inner_tl if left else atlas_wall_inner_tr
		return atlas_wall_inner_bl if left else atlas_wall_inner_br
	return atlas_roof
