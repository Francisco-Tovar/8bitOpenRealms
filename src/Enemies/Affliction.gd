extends Node2D
class_name Affliction
## What holds an enemy is seen on it: a block of ice, roots, or stars around its head.

const LOOKS := ["ice", "roots", "stun"]
var look := ""
var _age := 0.0

func show_as(what: String) -> void:
	if what != look:
		look = what
		_age = 0.0
		visible = what != ""
		queue_redraw()

func _process(delta: float) -> void:
	if look != "":
		_age += delta
		queue_redraw()

func _draw() -> void:
	match look:
		"ice":
			var block := PackedVector2Array([Vector2(-9, 8), Vector2(-11, 0), Vector2(-8, -8), Vector2(-2, -11), Vector2(6, -10), Vector2(10, -4), Vector2(11, 4), Vector2(8, 8)])
			draw_colored_polygon(block, Color(0.45, 0.82, 1.0, 0.55))
			block.append(block[0])
			draw_polyline(block, Color(0.80, 0.96, 1.0, 0.95), 1.0)
			draw_line(Vector2(-6, 3), Vector2(-3, -7), Color(1, 1, 1, 0.8), 1.0)
			draw_line(Vector2(-3, 4), Vector2(-1, -1), Color(1, 1, 1, 0.55), 1.0)
			draw_line(Vector2(4, 6), Vector2(8, -2), Color(0.25, 0.55, 0.85, 0.7), 1.0)
		"roots":
			var grown := minf(1.0, _age * 6.0)
			for i in 6:
				var x := -10.0 + i * 4.0
				var tip := Vector2(x * 0.45 + (2.0 if i % 2 else -2.0), 8.0 - (11.0 + (i % 3) * 3.0) * grown)
				var bend := Vector2(x * 1.15, lerpf(9.0, tip.y, 0.5))
				draw_polyline(PackedVector2Array([Vector2(x, 9), bend, tip]), Color(0.10, 0.07, 0.05), 3.0)
				draw_polyline(PackedVector2Array([Vector2(x, 9), bend, tip]), Color(0.30, 0.42, 0.16) if i % 2 else Color(0.40, 0.27, 0.15), 1.5)
		"stun":
			for i in 3:
				var at := _age * 5.0 + TAU * i / 3.0
				var spot := Vector2(cos(at) * 9.0, -13.0 + sin(at) * 3.0).round()
				draw_rect(Rect2(spot + Vector2(-1, -2), Vector2(2, 4)), Color(1.4, 1.15, 0.4))
				draw_rect(Rect2(spot + Vector2(-2, -1), Vector2(4, 2)), Color(1.4, 1.15, 0.4))
