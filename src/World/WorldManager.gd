extends Node

var chunk_size: float = 256.0
var active_chunks: Dictionary = {}
var chunk_memory: Dictionary = {}

var chunk_scene: PackedScene = preload("res://src/World/WorldChunk.tscn")
var world_root: Node = null

var current_grid_pos: Vector2i = Vector2i(-9999, -9999)
var first_spawn_done: bool = false

func _ready():
    # Attempt to find world root on start
    await get_tree().process_frame
    if not world_root:
        _find_world_root()

func update_grid(player_pos: Vector2) -> void:
    var new_grid_pos = Vector2i(floor(player_pos.x / chunk_size), floor(player_pos.y / chunk_size))
    
    if new_grid_pos != current_grid_pos:
        current_grid_pos = new_grid_pos
        _recalculate_active_chunks()

func _recalculate_active_chunks() -> void:
    if not world_root:
        _find_world_root()
        if not world_root: return
        
    var required_chunks = []
    
    # 3x3 required chunks
    for x in range(-1, 2):
        for y in range(-1, 2):
            required_chunks.append(current_grid_pos + Vector2i(x, y))
            
    # Unload chunks that are not in the 3x3
    var chunks_to_remove = []
    for pos in active_chunks.keys():
        if not required_chunks.has(pos):
            # Example: Save state to chunk_memory
            # chunk_memory[pos] = active_chunks[pos].get_state()
            
            var chunk_node = active_chunks[pos]
            chunk_node.queue_free()
            chunks_to_remove.append(pos)
            
    for pos in chunks_to_remove:
        active_chunks.erase(pos)
        
    # Load required chunks
    for pos in required_chunks:
        if not active_chunks.has(pos):
            var new_chunk = chunk_scene.instantiate() as WorldChunk
            world_root.add_child(new_chunk)
            new_chunk.initialize(pos)
            active_chunks[pos] = new_chunk
            
            # SAFE SPAWN: If this is the start chunk (0,0), find a valid floor for player
            if pos == Vector2i.ZERO and not first_spawn_done:
                first_spawn_done = true
                _teleport_player_to_safe_zone(new_chunk)

func _teleport_player_to_safe_zone(chunk: WorldChunk):
    var world_root = get_tree().root.get_node_or_null("Main/GameLayer/TubeContainer/GameViewport/WorldRoot")
    if world_root and world_root.has_node("Player"):
        var player = world_root.get_node("Player")
        player.global_position = chunk.get_first_floor_pos()
        print("WorldManager: Player spawned safely at ", player.global_position)
            
    if StatBus:
        StatBus.map_updated.emit(active_chunks)

func _find_world_root():
    world_root = get_tree().get_root().find_child("WorldRoot", true, false)
    if world_root:
        print("WorldManager: Found WorldRoot at ", world_root.get_path())

