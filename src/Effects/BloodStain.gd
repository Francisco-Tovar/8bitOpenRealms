extends Polygon2D
## A small splat made of square pixels, matching the rest of the art.

var _pixels: Dictionary = {}

func init_with_damage(damage: int):
	position = position.round()
	var pos := Vector2i.ZERO
	for i in clampi(int(damage / 12.0), 5, 14):
		_pixels[pos] = Color("5e0f14") if randf() < 0.35 else Color("8c1a1c")
		pos += [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT].pick_random()
	for i in 2: # Loose drops
		_pixels[Vector2i(randi_range(-6, 6), randi_range(-4, 4))] = Color("8c1a1c")
	modulate.a = 0.75
	queue_redraw()

func _draw() -> void:
	for p: Vector2i in _pixels:
		draw_rect(Rect2(p, Vector2.ONE), _pixels[p])
