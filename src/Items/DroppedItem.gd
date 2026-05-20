extends Area2D
class_name DroppedItem

@export var item_resource: ItemData
var is_flying: bool = false

var is_mouse_hovering: bool = false
var hover_time: float = 0.0

func setup_item(item: ItemData):
	if item:
		if not item.has_rolled:
			var base_path = item.resource_path
			item_resource = item.duplicate(true)
			item_resource.set_meta("base_path", base_path)
			item_resource.roll_stats()
		else:
			item_resource = item
			
	if has_node("Sprite2D") and item_resource:
		$Sprite2D.texture = item_resource.icon
		var v_scale = item_resource.visual_scale if "visual_scale" in item_resource else 1.0
		$Sprite2D.scale = Vector2(0.75, 0.75) * v_scale # Scale to fit retro style

func _ready():
	if item_resource:
		if not item_resource.has_rolled:
			var base_path = item_resource.resource_path
			item_resource = item_resource.duplicate(true)
			item_resource.set_meta("base_path", base_path)
			item_resource.roll_stats()
			
	if item_resource and has_node("Sprite2D"):
		$Sprite2D.texture = item_resource.icon
		var v_scale = item_resource.visual_scale if "visual_scale" in item_resource else 1.0
		$Sprite2D.scale = Vector2(0.75, 0.75) * v_scale
	
	body_entered.connect(_on_body_entered)
	if not is_flying:
		_ensure_safe_spawn()
		var tween = create_tween().set_loops()
		tween.tween_property($Sprite2D, "position:y", -2.0, 0.5).set_trans(Tween.TRANS_SINE)
		tween.tween_property($Sprite2D, "position:y", 2.0, 0.5).set_trans(Tween.TRANS_SINE)

func _process(delta):
	# Custom distance-based hover engine: 100% immune to CanvasLayer mouse interception!
	if is_flying or not item_resource: return
	
	var m_pos = get_global_mouse_position()
	var dist = global_position.distance_to(m_pos)
	
	# Radius threshold of 16.0 pixels provides a comfortable and generous interactive area!
	if dist <= 16.0:
		if not is_mouse_hovering:
			is_mouse_hovering = true
			hover_time = 0.0
		else:
			hover_time += delta
			if hover_time >= 1.0:
				StatBus.show_tooltip.emit(item_resource, global_position)
	else:
		if is_mouse_hovering:
			is_mouse_hovering = false
			hover_time = 0.0
			StatBus.hide_tooltip.emit()

func _exit_tree():
	# Graceful cleanup to prevent ghost tooltips
	if is_mouse_hovering:
		StatBus.hide_tooltip.emit()

func launch_item(start_pos: Vector2, target_pos: Vector2):
	global_position = start_pos
	is_flying = true
	monitoring = false
	
	# Parabolic Arc Tweens: 0.4s flight time
	var throw_time = 0.4
	
	# 1. Linear trajectory in space
	var pos_tween = create_tween()
	pos_tween.tween_property(self, "global_position", target_pos, throw_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	# 2. Parabolic vertical height jump
	var peak_height = -28.0
	var height_tween = create_tween().set_trans(Tween.TRANS_QUAD)
	height_tween.tween_property($Sprite2D, "position:y", peak_height, throw_time / 2.0).set_ease(Tween.EASE_OUT)
	height_tween.tween_property($Sprite2D, "position:y", 0.0, throw_time / 2.0).set_ease(Tween.EASE_IN)
	
	# 3. Scale sizing to simulate vertical height (pseudo-3D)
	var v_scale = item_resource.visual_scale if (item_resource and "visual_scale" in item_resource) else 1.0
	var scale_tween = create_tween().set_trans(Tween.TRANS_QUAD)
	scale_tween.tween_property($Sprite2D, "scale", Vector2(1.2, 1.2) * v_scale, throw_time / 2.0).set_ease(Tween.EASE_OUT)
	scale_tween.tween_property($Sprite2D, "scale", Vector2(0.75, 0.75) * v_scale, throw_time / 2.0).set_ease(Tween.EASE_IN)
	
	# 4. Playful physical rotation spin
	var spin_tween = create_tween()
	spin_tween.tween_property($Sprite2D, "rotation", deg_to_rad(360.0), throw_time)
	
	# Wait for throw landing
	await pos_tween.finished
	
	is_flying = false
	monitoring = true
	$Sprite2D.rotation = 0.0
	
	# Ensure safe positioning in case we landed on a wall
	_ensure_safe_spawn()
	
	# Small landing visual sound
	if AudioManager and AudioManager.has_method("play_hit"):
		AudioManager.play_hit()
		
	# Spawn a small landing text/effect
	if StatBus:
		StatBus.spawn_text.emit(global_position, "*thud*", Color.DIM_GRAY, true)
		
	# Fall into gentle idle hover animation
	var hover_tween = create_tween().set_loops()
	hover_tween.tween_property($Sprite2D, "position:y", -2.0, 0.5).set_trans(Tween.TRANS_SINE)
	hover_tween.tween_property($Sprite2D, "position:y", 2.0, 0.5).set_trans(Tween.TRANS_SINE)

func _ensure_safe_spawn():
	await get_tree().process_frame # Wait for physics sync
	var space_state = get_world_2d().direct_space_state
	var player = get_tree().get_nodes_in_group("player").front()
	var push_dir = Vector2.UP # Fallback
	if player:
		push_dir = (player.global_position - global_position).normalized()
	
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
	if is_flying: return
	if body.is_in_group("player"):
		var inv = body.inventory
		if inv and item_resource:
			var added = inv.add_to_bag(item_resource, 1)
			if added:
				if is_mouse_hovering:
					is_mouse_hovering = false
					StatBus.hide_tooltip.emit()
				
				if item_resource.type == ItemData.ItemType.CONSUMABLE:
					AudioManager.play_potion()
				else:
					if AudioManager.has_method("play_click"):
						AudioManager.play_click()
				
				if StatBus:
					StatBus.spawn_text.emit(global_position, "+ " + item_resource.name, Color.GREEN, false)
				queue_free()
			else:
				if StatBus:
					StatBus.spawn_text.emit(global_position, "Bag is Full!", Color.RED, true)
