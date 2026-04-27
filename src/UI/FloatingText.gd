extends Label

func setup(pos: Vector2, val: String, color: Color, is_crit: bool = false):
	text = val
	global_position = pos
	modulate = color
	
	pivot_offset = size / 2.0 # Ensure scaling happens from center
	
	# Small random offset to avoid overlapping numbers
	global_position.x += randf_range(-10, 10)
	global_position.y += randf_range(-5, 5)
	
	# Animation
	var dur = 1.8 if is_crit else 1.2 # Doubled duration for better reading
	var scale_target = Vector2(1.8, 1.8) if is_crit else Vector2(1.2, 1.2)
	var drift_dist = 100 if is_crit else 75 # More distance to float
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "global_position:y", global_position.y - drift_dist, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, dur * 0.66).set_delay(dur * 0.33)
	tween.tween_property(self, "scale", scale_target, 0.1)
	
	tween.finished.connect(queue_free)
