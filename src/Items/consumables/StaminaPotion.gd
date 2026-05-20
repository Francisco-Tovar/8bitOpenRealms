extends Area2D
class_name StaminaPotion

@export var restore_amount: float = 20.0
var item_resource: ItemData

var is_mouse_hovering: bool = false
var hover_time: float = 0.0

func _ready():
	add_to_group("potions")
	
	# Dynamically load the correct inventory resource
	if restore_amount <= 20.0:
		item_resource = preload("res://src/Items/consumables/StaminaPotion_Small.tres")
	else:
		item_resource = preload("res://src/Items/consumables/StaminaPotion_Large.tres")
		
	# Scale up the sprite slightly to compensate for texture padding on the ground
	$Sprite2D.scale = Vector2(2.0, 2.0)
	
	# Simple animation: hover up and down
	var tween = create_tween().set_loops()
	tween.tween_property($Sprite2D, "position:y", -2.0, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_property($Sprite2D, "position:y", 2.0, 0.5).set_trans(Tween.TRANS_SINE)
	
	body_entered.connect(_on_body_entered)
	
	# Physics-based safe positioning
	_ensure_safe_spawn()

func _process(delta):
	# Custom distance-based hover engine: 100% immune to CanvasLayer mouse interception!
	if not item_resource: return
	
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
		var inv = body.inventory
		if inv and item_resource:
			var added = inv.add_to_bag(item_resource, 1)
			if added:
				if is_mouse_hovering:
					is_mouse_hovering = false
					StatBus.hide_tooltip.emit()
				AudioManager.play_potion()
				queue_free()
				return
				
		# Fallback: If bag is full and player stamina is low, consume it directly from the floor!
		if body.has_method("restore_stamina") and body.mp < body.max_mp:
			if is_mouse_hovering:
				is_mouse_hovering = false
				StatBus.hide_tooltip.emit()
			body.restore_stamina(restore_amount)
			AudioManager.play_potion()
			queue_free()
