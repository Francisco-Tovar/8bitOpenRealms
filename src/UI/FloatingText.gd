extends Label
## A number or short word that rises from something in the world.
## Damage numbers live in the world itself; words go on the HUD, where text is sharp.

var _anchor: Node2D = null # Any node of the world, to find its place on the HUD
var _spot: Vector2
var rise: float = 0.0

func setup(pos: Vector2, val: String, color: Color, is_crit: bool = false) -> void:
	_start(pos + Vector2(randf_range(-9, 9), randf_range(-10, -2)), val, color, 13 if is_crit else 10, 4 if is_crit else 3, is_crit)

func setup_on_hud(anchor: Node2D, pos: Vector2, val: String, color: Color, is_big: bool = false) -> void:
	_anchor = anchor
	_start(pos + Vector2(randf_range(-6, 6), -14), val, color, 28 if is_big else 20, 7, is_big)

func _start(pos: Vector2, val: String, color: Color, font_size: int, outline: int, is_big: bool) -> void:
	_spot = pos
	text = val
	add_theme_color_override("font_color", color)
	add_theme_color_override("font_outline_color", Color(0.03, 0.025, 0.03, 0.98))
	add_theme_constant_override("outline_size", outline)
	add_theme_font_size_override("font_size", font_size)
	reset_size()
	pivot_offset = size / 2.0

	var dur := 1.25 if is_big else 0.95
	scale = Vector2(0.65, 0.65)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "rise", 36.0 if is_big else 26.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE * (1.45 if is_big else 1.12), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, dur * 0.50).set_delay(dur * 0.48)
	tween.finished.connect(queue_free)
	_process(0.0)

func _process(_delta: float) -> void:
	var at := _spot + Vector2(0, -rise)
	if _anchor == null:
		global_position = at
	elif is_instance_valid(_anchor):
		global_position = InteractPrompt.to_ui(_anchor, at) - size / 2.0
