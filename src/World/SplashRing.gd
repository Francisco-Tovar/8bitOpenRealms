extends Node2D
class_name SplashRing
## An explosion on the ground: a flash, a ring that runs outward, and sparks.

const LIFE := 0.34
var _radius: float
var _color: Color
var _age := 0.0

static func spawn(where: Node, at: Vector2, radius: float, color: Color) -> void:
	var ring := SplashRing.new()
	ring._radius = radius
	ring._color = color
	ring.position = at
	ring.z_index = 4
	where.add_child(ring)

func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var part := _age / LIFE
	var out := 1.0 - pow(1.0 - part, 3.0)
	draw_circle(Vector2.ZERO, _radius * out, Color(_color * 1.3, 0.38 * (1.0 - part)))
	draw_circle(Vector2.ZERO, _radius * 0.5 * (1.0 - part), Color(1.6, 1.5, 1.3, 0.8 * (1.0 - part)))
	draw_arc(Vector2.ZERO, _radius * out, 0.0, TAU, 36, Color(_color * 1.5, 1.0 - part), 3.0 * (1.0 - part) + 1.0)
	for i in 10:
		var at := (Vector2.from_angle(i * 2.4) * _radius * out * (0.6 + 0.06 * (i % 7))).round()
		draw_rect(Rect2(at, Vector2(2, 2)), Color(1.6, 1.35, 0.9, 1.0 - part))
