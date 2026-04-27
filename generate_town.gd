extends SceneTree

func _init():
	print("Generating Town Biome Resources...")
	
	# Create TileSet
	var ts = TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	
	# Add Physics Layer
	ts.add_physics_layer()
	
	var atlas = TileSetAtlasSource.new()
	atlas.texture = load("res://src/Assets/kenney_tiny-town/Tilemap/tilemap_packed.png")
	atlas.texture_region_size = Vector2i(16, 16)
	
	# Create basic tiles (assume 12x12 atlas approx)
	var tex_w = 12
	var tex_h = 10
	for y in range(tex_h):
		for x in range(tex_w):
			atlas.create_tile(Vector2i(x, y))
			
	ts.add_source(atlas, 0)
	
	DirAccess.make_dir_absolute("res://src/World/Biomes")
	
	var err = ResourceSaver.save(ts, "res://src/World/Biomes/TownTileSet.tres")
	print("TileSet Save: ", err)
	
	# Create Biome
	var biome = Biome.new()
	biome.tileset = load("res://src/World/Biomes/TownTileSet.tres")
	
	# Assign some random/basic coordinates for Tiny Town
	# 0,0 is usually grass in Kenney Town
	biome.atlas_floor = Vector2i(0, 0) 
	biome.atlas_floor_var1 = Vector2i(1, 0)
	biome.atlas_floor_var2 = Vector2i(0, 1)
	
	# 4,5 is often a brick wall or roof
	biome.atlas_roof = Vector2i(1, 1)
	biome.atlas_wall = Vector2i(4, 5)
	
	# Walls
	biome.atlas_wall_top = Vector2i(4, 4)
	biome.atlas_wall_bottom = Vector2i(4, 6)
	biome.atlas_wall_left = Vector2i(3, 5)
	biome.atlas_wall_right = Vector2i(5, 5)
	
	biome.atlas_wall_corner_tl = Vector2i(3, 4)
	biome.atlas_wall_corner_tr = Vector2i(5, 4)
	biome.atlas_wall_corner_bl = Vector2i(3, 6)
	biome.atlas_wall_corner_br = Vector2i(5, 6)
	
	err = ResourceSaver.save(biome, "res://src/World/Biomes/TownBiome.tres")
	print("Biome Save: ", err)
	
	quit()
