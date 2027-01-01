extends Area2D

var value: int = 1

func _ready():
	add_to_group("gold")
	
	# Simple animation: rotate and hover
	var tween = create_tween().set_loops()
	tween.tween_property($Sprite2D, "rotation_degrees", 360.0, 2.0).from(0.0)
	
	var hover_tween = create_tween().set_loops()
	hover_tween.tween_property($Sprite2D, "position:y", -2.0, 0.4).set_trans(Tween.TRANS_SINE)
	hover_tween.tween_property($Sprite2D, "position:y", 2.0, 0.4).set_trans(Tween.TRANS_SINE)
	
	body_entered.connect(_on_body_entered)
	
	# Physics-based safe positioning
	_ensure_safe_spawn()

func _ensure_safe_spawn():
	await get_tree().process_frame # Wait for physics sync
	
	var space_state = get_world_2d().direct_space_state
	var player = get_tree().get_nodes_in_group("player").front()
	var push_dir = Vector2.UP # Fallback
	if player:
		push_dir = (player.global_position - global_position).normalized()
	
	# Expanding check: if we are in a wall, push towards player
	for i in range(10): # Try 10 push increments
		var query = PhysicsPointQueryParameters2D.new()
		query.position = global_position
		query.collision_mask = 1 # Scenario/Walls Layer
		
		var result = space_state.intersect_point(query, 1)
		if result.is_empty():
			# We are in the clear!
			break
		else:
			# Push out
			global_position += push_dir * 8.0 # Move half-tile distance
			# If we pushed too much and player is null, just break
			if i == 9: 
				print("GoldCoin: Failed to find safe spot after 10 tries. Forcing spawn.")

func _on_body_entered(body):
	if body.is_in_group("player"):
		if body.has_method("collect_gold"):
			body.collect_gold(value)
		queue_free()
