extends Control

var _active_chunks: Dictionary = {}

func _ready() -> void:
    if StatBus:
        StatBus.map_updated.connect(_on_map_updated)

func _on_map_updated(chunks: Dictionary) -> void:
    _active_chunks = chunks
    queue_redraw()

func _draw() -> void:
    var center = size / 2.0
    var scale_factor = 10.0 # 1 chunk = 10 pixels roughly
    
    # Needs to find centering relative to the player chunk
    var current_grid_pos = Vector2i.ZERO
    if WorldManager:
        current_grid_pos = WorldManager.current_grid_pos
        
    for pos in _active_chunks.keys():
        var diff = Vector2(pos) - Vector2(current_grid_pos)
        var draw_pos = center + (diff * scale_factor) - Vector2(scale_factor/2, scale_factor/2)
        draw_rect(Rect2(draw_pos, Vector2(scale_factor, scale_factor)), Color.GREEN)
    
    # Draw player in center
    draw_rect(Rect2(center - Vector2(2,2), Vector2(4, 4)), Color.WHITE)
