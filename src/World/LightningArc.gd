extends Node2D
class_name LightningArc
## A crooked line of light from one point to another, gone in a blink.

var _points := PackedVector2Array()
var _color: Color
var _age := 0.0
const LIFE := 0.18

static func spawn(where: Node, from: Vector2, to: Vector2, color: Color) -> void:
	var arc := LightningArc.new()
	arc._color = color
	arc.z_index = 6
	arc.position = from
	var steps := maxi(2, int(from.distance_to(to) / 9.0))
	var side := (to - from).orthogonal().normalized()
	for i in steps + 1:
		var bend := 0.0 if i == 0 or i == steps else randf_range(-6.0, 6.0)
		arc._points.append(((to - from) * i / steps + side * bend).round())
	where.add_child(arc)

func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var fade := 1.0 - _age / LIFE
	draw_polyline(_points, Color(_color * 1.4, 0.45 * fade), 4.0)
	draw_polyline(_points, Color(Color.WHITE * 1.5, fade), 1.5)
