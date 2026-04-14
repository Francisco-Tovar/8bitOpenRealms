extends Polygon2D

func init_with_damage(damage: int):
	# Calculate scale factor (Dagger 25 -> 0.5, Sword 60 -> 1.0)
	var scale_factor = clamp(damage / 60.0, 0.3, 1.5)
	
	# Procedural pixel-splat shape
	var points = PackedVector2Array()
	var num_points = randi_range(5, 8)
	var base_radius = randf_range(3, 7) * scale_factor
	
	for i in range(num_points):
		var angle = (PI * 2 / num_points) * i
		var r = base_radius + randf_range(-2, 2) * scale_factor
		points.append(Vector2(cos(angle), sin(angle)) * r)
	
	# Close the loop
	polygon = points
	
	# Randomize look
	rotation = randf_range(0, TAU)
	var s = randf_range(0.8, 1.2)
	scale = Vector2(s, s)
	
	# Blood color (Dark Red)
	color = Color(0.6, 0.0, 0.0, randf_range(0.6, 0.9))
