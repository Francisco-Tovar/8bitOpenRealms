extends Area2D
class_name HealthPotion

@export var heal_amount: float = 10.0

func _ready():
	add_to_group("potions")
	# Simple animation: hover up and down
	var tween = create_tween().set_loops()
	tween.tween_property($Sprite2D, "position:y", -2.0, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_property($Sprite2D, "position:y", 2.0, 0.5).set_trans(Tween.TRANS_SINE)
	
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
	for i in range(10): 
		var query = PhysicsPointQueryParameters2D.new()
		query.position = global_position
		query.collision_mask = 1 # Scenario/Walls Layer
		
		var result = space_state.intersect_point(query, 1)
		if result.is_empty():
			break
		else:
			global_position += push_dir * 8.0 

func _on_body_entered(body):
	if body.is_in_group("player"):
		if body.has_method("heal"):
			body.heal(heal_amount)
		AudioManager.play_potion()
		queue_free()
