extends Label

func setup(pos: Vector2, val: String, color: Color, is_crit: bool = false):
	text = val
	global_position = pos + Vector2(randf_range(-9, 9), randf_range(-10, -2))
	modulate = Color.WHITE
	add_theme_color_override("font_color", color)
	add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08, 0.98))
	add_theme_constant_override("outline_size", 4 if is_crit else 3)
	add_theme_font_size_override("font_size", 13 if is_crit else 10)

	pivot_offset = size / 2.0
	var dur = 1.25 if is_crit else 0.95
	var peak_scale = Vector2(1.45, 1.45) if is_crit else Vector2(1.12, 1.12)
	var drift_dist = 36.0 if is_crit else 26.0

	scale = Vector2(0.65, 0.65)
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "global_position:y", global_position.y - drift_dist, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", peak_scale, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, dur * 0.50).set_delay(dur * 0.48)
	tween.finished.connect(queue_free)
