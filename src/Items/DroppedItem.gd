extends Area2D
class_name DroppedItem
## An item on the ground. Picked up with a click from close by (see PlayerBase._try_pick_up).

@export var item_resource: ItemData
var is_flying: bool = false

var is_mouse_hovering: bool = false
var hover_time: float = 0.0
var _reachable: bool = false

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
		_apply_fitted_sprite_scale()
	queue_redraw()

func _ready():
	add_to_group("pickups")
	if item_resource:
		if not item_resource.has_rolled:
			var base_path = item_resource.resource_path
			item_resource = item_resource.duplicate(true)
			item_resource.set_meta("base_path", base_path)
			item_resource.roll_stats()
			
	if item_resource and has_node("Sprite2D"):
		$Sprite2D.texture = item_resource.icon
		_apply_fitted_sprite_scale()
	
	if not is_flying:
		_ensure_safe_spawn()
		var tween = create_tween().set_loops()
		tween.tween_property($Sprite2D, "position:y", -2.0, 0.5).set_trans(Tween.TRANS_SINE)
		tween.tween_property($Sprite2D, "position:y", 2.0, 0.5).set_trans(Tween.TRANS_SINE)
	queue_redraw()

func _get_fitted_scale() -> Vector2:
	var v_scale = item_resource.visual_scale if (item_resource and "visual_scale" in item_resource) else 1.0
	if item_resource and item_resource.icon:
		var max_dim = float(max(1, max(item_resource.icon.get_width(), item_resource.icon.get_height())))
		# Target 16px world size, so a 16x16 art tile (stored at 3x) lands on whole pixels.
		var base_fit = 16.0 / max_dim
		return Vector2(base_fit, base_fit) * v_scale
	return Vector2(0.75, 0.75) * v_scale

func _apply_fitted_sprite_scale():
	if has_node("Sprite2D"):
		$Sprite2D.scale = _get_fitted_scale()

func _draw():
	if not item_resource: return
	# SOUL-style ground rarity aura & vertical loot beam for Uncommon+ gear
	var col = ItemData.get_rarity_color(item_resource.rarity)
	draw_circle(Vector2(0, 4), 7.5, Color(0, 0, 0, 0.38))
	if is_mouse_hovering:
		# White when it can be picked up, grey when it is too far away
		draw_arc(Vector2(0, 0), 12.0, 0.0, TAU, 24, Color.WHITE if _reachable else Color(0.6, 0.6, 0.65, 0.7), 1.0)
	if item_resource.power != "": # A star above everything that has a power
		for way: Vector2 in [Vector2(0, 6), Vector2(3, 0)]:
			draw_line(Vector2(0, -16) - way, Vector2(0, -16) + way, Power.COLOR, 2.0)
	if item_resource.type != ItemData.ItemType.CONSUMABLE:
		draw_arc(Vector2(0, 3), 8.0, 0.0, TAU, 20, Color(col.r, col.g, col.b, 0.75), 1.3)
		if item_resource.rarity >= ItemData.Rarity.RARE:
			draw_line(Vector2(0, 2), Vector2(0, -22), Color(col.r, col.g, col.b, 0.42), 2.2)
			draw_line(Vector2(0, 2), Vector2(0, -14), Color(1.0, 1.0, 1.0, 0.45), 1.0)

func _process(delta):
	# Custom distance-based hover engine: 100% immune to CanvasLayer mouse interception!
	if is_flying or not item_resource: return
	
	if not TouchControls.on and is_clickable_at(get_global_mouse_position()):
		if not is_mouse_hovering:
			is_mouse_hovering = true
			hover_time = 0.0
		else:
			hover_time += delta
			if hover_time >= 0.25:
				StatBus.show_tooltip.emit(item_resource, global_position)
		_reachable = is_in_reach_of(get_tree().get_first_node_in_group("player"))
		queue_redraw()
	else:
		if is_mouse_hovering:
			is_mouse_hovering = false
			hover_time = 0.0
			StatBus.hide_tooltip.emit()
			queue_redraw()

func _exit_tree():
	# Graceful cleanup to prevent ghost tooltips
	if is_mouse_hovering:
		StatBus.hide_tooltip.emit()

func launch_item(start_pos: Vector2, target_pos: Vector2):
	global_position = start_pos
	is_flying = true
	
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
	var base_fit = _get_fitted_scale()
	var scale_tween = create_tween().set_trans(Tween.TRANS_QUAD)
	scale_tween.tween_property($Sprite2D, "scale", base_fit * 1.45, throw_time / 2.0).set_ease(Tween.EASE_OUT)
	scale_tween.tween_property($Sprite2D, "scale", base_fit, throw_time / 2.0).set_ease(Tween.EASE_IN)
	
	# 4. Playful physical rotation spin
	var spin_tween = create_tween()
	spin_tween.tween_property($Sprite2D, "rotation", deg_to_rad(360.0), throw_time)
	
	# Wait for throw landing
	await pos_tween.finished
	
	is_flying = false
	$Sprite2D.rotation = 0.0
	
	# Ensure safe positioning in case we landed on a wall
	_ensure_safe_spawn()
	
	# Small landing visual sound
	if AudioManager and item_resource:
		AudioManager.play_at("drop_rare" if item_resource.rarity >= ItemData.Rarity.RARE else "drop", global_position)
		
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

func is_clickable_at(point: Vector2, slack: float = 0.0) -> bool:
	return not is_flying and item_resource != null and global_position.distance_to(point) <= 14.0 + slack

func is_in_reach_of(player: PlayerBase) -> bool:
	return player != null and global_position.distance_to(player.global_position) <= player.pickup_reach

func pick_up(player: PlayerBase) -> void:
	if not player.inventory.add_to_bag(item_resource, 1):
		StatBus.spawn_text.emit(global_position, "Bag is Full!", Color(1.0, 0.45, 0.45), true)
		AudioManager.play("denied")
		return
	if item_resource.type == ItemData.ItemType.CONSUMABLE:
		AudioManager.play("pickup")
	elif item_resource.rarity >= ItemData.Rarity.RARE:
		AudioManager.play("loot_rare")
	else:
		AudioManager.play("loot")
	StatBus.loot_acquired.emit(item_resource, 1)
	remove_from_group("pickups")
	queue_free()
