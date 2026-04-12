extends Node2D
class_name WorldChunk

var grid_pos: Vector2i = Vector2i.ZERO

func initialize(pos: Vector2i) -> void:
    grid_pos = pos
    position = Vector2(pos.x * 256.0, pos.y * 256.0)
    
    # Optional debug visualization (checkerboard pattern logic)
    var is_even = (pos.x + pos.y) % 2 == 0
    if is_even:
        $FloorVisual.color = Color(0.15, 0.15, 0.15, 1.0)
    else:
        $FloorVisual.color = Color(0.1, 0.1, 0.1, 1.0)
