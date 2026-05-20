extends Resource
class_name Biome

@export_category("Base Config")
@export var tileset: TileSet = null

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
@export var basic_enemy_scenes: Array[PackedScene] = []
@export var elite_enemy_scenes: Array[PackedScene] = []
@export var boss_scene: PackedScene = null

@export_category("Loot Tables")
@export var normal_loot_table: Array[LootEntry] = []
@export var elite_loot_table: Array[LootEntry] = []
@export var boss_loot_table: Array[LootEntry] = []

func get_tile_for_character(chunk: Node2D, pattern: Array[String], logical_grid: Array, x: int, y: int, tile_char: String, rng: RandomNumberGenerator) -> Vector2i:
	var atlas_coords = atlas_roof
	
	match tile_char:
		".", "+":
			logical_grid[y][x] = chunk.TileType.FLOOR if tile_char == "." else chunk.TileType.ENTRY
			
			var is_facade = chunk._is_wall_at(pattern, x, y - 1) and chunk._is_floor_at(pattern, x, y + 1)
			if is_facade:
				logical_grid[y][x] = chunk.TileType.FACADE
				var left_is_floor = chunk._is_floor_at(pattern, x - 1, y)
				var right_is_floor = chunk._is_floor_at(pattern, x + 1, y)
				var tl_diag_is_floor = chunk._is_floor_at(pattern, x - 1, y - 1)
				var tr_diag_is_floor = chunk._is_floor_at(pattern, x + 1, y - 1)
				
				if left_is_floor and tl_diag_is_floor:
					atlas_coords = atlas_facade_l_corner
				elif right_is_floor and tr_diag_is_floor:
					atlas_coords = atlas_facade_r_corner
				else:
					var f_roll = rng.randf()
					if f_roll < 0.01:
						atlas_coords = atlas_facade_flag
					elif f_roll < 0.06:
						atlas_coords = atlas_wall_alt_brick
					elif f_roll < 0.07:
						atlas_coords = atlas_wall_grate
					else:
						atlas_coords = atlas_wall
			else:
				var north_is_facade = chunk._is_facade_at(pattern, x, y - 1)
				var east_is_solid = chunk._is_wall_at(pattern, x + 1, y) or chunk._is_facade_at(pattern, x + 1, y)
				var ne_is_facade = chunk._is_facade_at(pattern, x + 1, y - 1)
				
				if north_is_facade:
					logical_grid[y][x] = chunk.TileType.SHADOW
					var east_is_wall = chunk._is_wall_at(pattern, x + 1, y) or chunk._is_facade_at(pattern, x + 1, y)
					var ne_diag_is_wall = chunk._is_wall_at(pattern, x + 1, y - 1) or chunk._is_facade_at(pattern, x + 1, y - 1)
					
					if east_is_wall and ne_diag_is_wall:
						atlas_coords = atlas_shadow_corner
					else:
						var s_roll = rng.randf()
						if s_roll < 0.05:
							atlas_coords = atlas_shadow_detail
						else:
							atlas_coords = atlas_shadow_plain
				elif east_is_solid:
					logical_grid[y][x] = chunk.TileType.SHADOW
					
					var use_corner = false
					var is_east_facade = chunk._is_facade_at(pattern, x + 1, y)
					if not is_east_facade:
						var se_diag_is_solid = chunk._is_wall_at(pattern, x + 1, y + 1) or chunk._is_facade_at(pattern, x + 1, y + 1)
						if not se_diag_is_solid:
							use_corner = true
							
					if use_corner:
						atlas_coords = atlas_shadow
					else:
						var v_roll = rng.randf()
						if v_roll < 0.10:
							atlas_coords = atlas_shadow_var
						else:
							atlas_coords = atlas_shadow_std
				elif ne_is_facade:
					logical_grid[y][x] = chunk.TileType.SHADOW
					atlas_coords = atlas_shadow
				else:
					logical_grid[y][x] = chunk.TileType.FLOOR if tile_char == "." else chunk.TileType.ENTRY
					var roll = rng.randf()
					if roll < 0.03:
						atlas_coords = atlas_floor_var1
					elif roll < 0.04:
						atlas_coords = atlas_floor_var2
					else:
						atlas_coords = atlas_floor
		"#":
			var top_is_floor = chunk._is_floor_at(pattern, x, y - 1)
			var bottom_is_floor = chunk._is_floor_at(pattern, x, y + 1)
			var left_is_floor = chunk._is_floor_at(pattern, x - 1, y)
			var right_is_floor = chunk._is_floor_at(pattern, x + 1, y)
			
			var top_is_wall = chunk._is_wall_at(pattern, x, y - 1)
			var bottom_is_wall = chunk._is_wall_at(pattern, x, y + 1)
			var left_is_wall = chunk._is_wall_at(pattern, x - 1, y)
			var right_is_wall = chunk._is_wall_at(pattern, x + 1, y)
			
			var tl_diag_is_floor = chunk._is_floor_at(pattern, x - 1, y - 1)
			var tr_diag_is_floor = chunk._is_floor_at(pattern, x + 1, y - 1)
			var bl_diag_is_floor = chunk._is_floor_at(pattern, x - 1, y + 1)
			var br_diag_is_floor = chunk._is_floor_at(pattern, x + 1, y + 1)
			
			if top_is_floor and left_is_floor:
				atlas_coords = atlas_wall_corner_tl
			elif top_is_floor and right_is_floor:
				atlas_coords = atlas_wall_corner_tr
			elif bottom_is_floor and left_is_floor:
				atlas_coords = atlas_wall_corner_bl
			elif bottom_is_floor and right_is_floor:
				atlas_coords = atlas_wall_corner_br
			elif top_is_wall and left_is_wall and tl_diag_is_floor:
				atlas_coords = atlas_wall_inner_tl
			elif top_is_wall and right_is_wall and tr_diag_is_floor:
				atlas_coords = atlas_wall_inner_tr
			elif bottom_is_wall and left_is_wall and bl_diag_is_floor:
				atlas_coords = atlas_wall_inner_bl
			elif bottom_is_wall and right_is_wall and br_diag_is_floor:
				atlas_coords = atlas_wall_inner_br
			elif top_is_floor:
				atlas_coords = atlas_wall_top
			elif bottom_is_floor:
				atlas_coords = atlas_wall_bottom
			elif left_is_floor:
				atlas_coords = atlas_wall_left
			elif right_is_floor:
				atlas_coords = atlas_wall_right
			else:
				atlas_coords = atlas_wall
				
			logical_grid[y][x] = chunk.TileType.WALL
		"O":
			logical_grid[y][x] = chunk.TileType.ROOF
			var r_roll = rng.randf()
			if r_roll < 0.01:
				atlas_coords = atlas_roof_var1
			elif r_roll < 0.03:
				atlas_coords = atlas_roof_var2
			else:
				atlas_coords = atlas_roof
				
	# Lockdown: Temporarily turn non-entry '+' into walls if it's an elite room
	if chunk.elite_active and tile_char == "+":
		atlas_coords = atlas_wall
		logical_grid[y][x] = chunk.TileType.WALL
		
	return atlas_coords
