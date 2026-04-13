extends Node2D
class_name WorldChunk

var grid_pos: Vector2i = Vector2i.ZERO
var tile_size := 16

# We store our 16x16 logical tilemap data here
var map_data: Array = []
var static_body: StaticBody2D

var tex_floor = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0000.png")
var tex_wall_top = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0003.png")
var tex_wall_face = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0015.png")

const TILE_FLOOR = 0
const TILE_WALL_TOP = 1
const TILE_WALL_FACE = 2

func _ready():
    static_body = StaticBody2D.new()
    # Layer 1 = World/Walls, Layer 3 = Projectiles (setup later)
    static_body.collision_layer = 1 
    add_child(static_body)

func initialize(pos: Vector2i) -> void:
    grid_pos = pos
    position = Vector2(pos.x * 256.0, pos.y * 256.0)
    
    # Deterministic generation per chunk coordinate
    seed(hash(Vector2(pos.x, pos.y)))
    
    _generate_logical_grid()
    _build_collisions()
    
    queue_redraw()

func _generate_logical_grid() -> void:
    map_data.clear()
    
    # 1. Base Fill (Solid Walls)
    for y in range(16):
        var row = []
        for x in range(16):
            row.append(TILE_WALL_TOP)
        map_data.append(row)
        
    # 2. Carve Central Room (Dynamic room size based on chunk determinism)
    var room_w = randi_range(6, 10)
    var room_h = randi_range(6, 10)
    var start_x = 8 - (room_w / 2)
    var start_y = 8 - (room_h / 2)
    
    for y in range(start_y, start_y + room_h):
        for x in range(start_x, start_x + room_w):
            map_data[y][x] = TILE_FLOOR
            
    # 3. Carve Universal Connected Corridors
    # Fixed at 7 and 8 to ensure seamless chunk connections with any adjacent chunk
    for y in range(16):
        map_data[y][7] = TILE_FLOOR
        map_data[y][8] = TILE_FLOOR
    for x in range(16):
        map_data[7][x] = TILE_FLOOR
        map_data[8][x] = TILE_FLOOR
        
    # 4. Dungeon Architect Perspective Pass (Zelda-style elevation rule)
    for y in range(15):
        for x in range(16):
            if map_data[y][x] == TILE_WALL_TOP:
                if map_data[y+1][x] == TILE_FLOOR:
                    map_data[y][x] = TILE_WALL_FACE

func _build_collisions() -> void:
    # Clear old collisions if chunk is being reused
    for child in static_body.get_children():
        child.queue_free()
        
    # Run Length Encoding to combine horizontal wall blocks into single collision rectangles
    for y in range(16):
        var start_x = -1
        for x in range(16):
            var is_solid = (map_data[y][x] == TILE_WALL_TOP or map_data[y][x] == TILE_WALL_FACE)
            
            if is_solid and start_x == -1:
                start_x = x
            elif not is_solid and start_x != -1:
                _add_collision_rect(start_x, x - 1, y)
                start_x = -1
        
        # End of row catch
        if start_x != -1:
            _add_collision_rect(start_x, 15, y)

func _add_collision_rect(x1: int, x2: int, y: int) -> void:
    var width_tiles = (x2 - x1) + 1
    var shape = RectangleShape2D.new()
    shape.size = Vector2(width_tiles * tile_size, tile_size)
    
    var col_node = CollisionShape2D.new()
    col_node.shape = shape
    # Center of the generated rectangle
    col_node.position = Vector2(x1 * tile_size + (width_tiles * tile_size) / 2.0, y * tile_size + (tile_size / 2.0))
    static_body.add_child(col_node)

func _draw() -> void:
    # Render the specific logical tiles directly
    for y in range(16):
        for x in range(16):
            var tile_id = map_data[y][x]
            var tex: Texture2D = null
            
            match tile_id:
                TILE_FLOOR:
                    tex = tex_floor
                TILE_WALL_TOP:
                    tex = tex_wall_top
                TILE_WALL_FACE:
                    tex = tex_wall_face
                    
            if tex:
                draw_texture(tex, Vector2(x * tile_size, y * tile_size))
                
    # Debug overlay removed to appreciate the pixel art.
