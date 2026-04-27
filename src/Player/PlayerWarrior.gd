extends PlayerBase

@onready var hitbox_visual: Polygon2D = $SwordPivot/SwordArea/HitboxVisual
@onready var bash_visual: Polygon2D = $BashVisual
@onready var bash_area: Area2D = $BashArea
@onready var block_pivot: Node2D = $BlockPivot
@onready var block_visual: Polygon2D = $BlockPivot/BlockVisual

var _bashed_enemies = []
var _was_dodging = false

# Exhaustion system
var is_exhausted: bool = false
var exhaustion_timer: float = 0.0

func _ready():
	# Warrior specific stat adjustment
	hp = 250.0
	max_hp = 250.0
	move_speed = 85.0
	max_stamina = 120.0
	stamina = 120.0
	healing_multiplier = 1.5
	ammo = 6.0
	max_ammo = 6.0
	ammo_regen_rate = 0.5 # Half speed
	ranged_damage_multiplier = 1.5
	
	# Warrior combat stats
	base_melee_damage = 70.0
	base_ranged_damage = 35.0
	
	perks = [
		{ "text": "VETERAN HEAL", "is_class_perk": true }
	]
	
	super._ready()
	print("Warrior initialized with stats: HP ", hp, ", Speed ", move_speed)

func _physics_process(delta: float) -> void:
	# Exhaustion Timer
	if is_exhausted:
		exhaustion_timer -= delta
		if exhaustion_timer <= 0:
			is_exhausted = false
			if StatBus:
				StatBus.spawn_text.emit(global_position, "RECOVERED", Color.GREEN, false)
	
	# Block input and logic
	var block_input = Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE)
	
	# Block Logic: 
	# 1. Cannot block if exhausted.
	# 2. To START blocking, need >= 20 stamina (prevents flickering).
	# 3. To MAINTAIN blocking, need > 0 stamina.
	var can_start_block = not is_exhausted and stamina >= 20.0
	var can_maintain_block = not is_exhausted and stamina > 0.0
	
	if block_input and (can_maintain_block if is_blocking else can_start_block) and not is_dodging and not is_swinging:
		is_blocking = true
		stamina -= 20.0 * delta # Slightly higher drain for balance
		
		if stamina <= 0:
			stamina = 0
			is_blocking = false
			is_exhausted = true
			exhaustion_timer = 2.0
			if StatBus:
				StatBus.spawn_text.emit(global_position, "EXHAUSTED!", Color.YELLOW, true)
		
		StatBus.stamina_changed.emit(stamina, max_stamina)
	else:
		is_blocking = false
	
	super._physics_process(delta)
	
	# Handle specific Warrior animations and modifications
	if is_blocking:
		velocity *= 0.3 
		if sprite.animation != "block":
			sprite.play("block")
			
		# Focus on mouse
		var mouse_pos = get_global_mouse_position()
		sprite.flip_h = mouse_pos.x < global_position.x
		
		# Position and Rotate shield
		if block_pivot:
			block_pivot.visible = true
			block_pivot.rotation = (mouse_pos - global_position).angle()
			
			# Bullet Interception Logic
			_intercept_bullets()
	else:
		if block_pivot:
			block_pivot.visible = false
	
	# Detect start of dash
	if is_dodging and not _was_dodging:
		_bashed_enemies.clear()
		if bash_area:
			bash_area.monitoring = true
	
	if is_dodging:
		if sprite.animation != "shield_dash":
			sprite.play("shield_dash")
		
		# Show the full impact zone visual during the dash
		if bash_visual:
			bash_visual.visible = true
			bash_visual.modulate.a = 0.3 
			bash_visual.rotation = dodge_direction.angle()
			
		# Shield Bash Combat Logic
		if bash_area:
			var bodies = bash_area.get_overlapping_bodies()
			for body in bodies:
				if (body.is_in_group("enemies") or body.is_in_group("destructible")) and not _bashed_enemies.has(body):
					_execute_bash(body)
					
	else:
		if _was_dodging:
			if bash_area:
				bash_area.monitoring = false
			if bash_visual:
				var tween = create_tween()
				tween.tween_property(bash_visual, "modulate:a", 0.0, 0.2)
				tween.tween_callback(func(): bash_visual.visible = false)
	
	_was_dodging = is_dodging

func _intercept_bullets():
	if not BulletManager or BulletManager.bullets.is_empty():
		return
		
	# Shield position in world space
	var shield_dir = Vector2.from_angle(block_pivot.rotation)
	var shield_pos = global_position + shield_dir * 18.0
	
	for b in BulletManager.bullets:
		if not b.is_player_bullet:
			# Check distance to the "luna" zone
			if b.pos.distance_squared_to(shield_pos) < 256.0: # 16px radius around shield
				# Trigger damage on player, but the take_damage override will reduce it to 25%
				take_damage(b.damage, b.pos, false)
				b.lifespan = 0 # Destroy bullet
				
				# Flash block visual
				if block_visual:
					block_visual.modulate.a = 1.0
					var tween = create_tween()
					tween.tween_property(block_visual, "modulate:a", 0.47, 0.1)

# Override take_damage to support Directional blocking
func take_damage(amount: float, source_pos: Vector2 = Vector2.ZERO, should_knockback: bool = true):
	var final_amount = amount
	var final_knockback = should_knockback
	
	if is_blocking and source_pos != Vector2.ZERO:
		# Check if threat is within the blocking arc (facing the mouse)
		var block_angle = block_pivot.rotation
		var angle_to_source = (source_pos - global_position).angle()
		var angle_diff = absf(angle_difference(block_angle, angle_to_source))
		
		if angle_diff < PI/3: # Approx 60 degrees cone 
			final_amount = amount * 0.25 # 25% Damage (75% Reduction) on active block
			final_knockback = false 
			
			if StatBus:
				StatBus.spawn_text.emit(global_position, "BLOCKED!", Color.CYAN, true)
			apply_screenshake(2.0, 0.1)
		else:
			# Threat from behind!
			if StatBus:
				StatBus.spawn_text.emit(global_position, "BACK STAB!", Color.ORANGE_RED, false)
		
	super.take_damage(final_amount, source_pos, final_knockback)

func _execute_bash(collider):
	_bashed_enemies.append(collider)
	
	# Determine damage: 35.0 base with 45% variance
	var dmg_data = get_damage_data(35.0, 0.45)
	
	if collider.has_method("take_damage"):
		collider.take_damage(dmg_data.damage)
		apply_screenshake(12.0, 0.2)
		if StatBus:
			StatBus.spawn_text.emit(collider.global_position, "BASH!", Color.WHITE, true)
			if not collider.is_in_group("destructible"):
				StatBus.spawn_blood.emit(collider.global_position, dmg_data.damage)
	
	if collider.has_method("knockback"):
		var kb_dir = (collider.global_position - global_position).normalized()
		collider.knockback(kb_dir, 450.0)
	
	# Strong flash on impact
	if bash_visual:
		bash_visual.modulate.a = 1.0
		var tween = create_tween()
		tween.tween_property(bash_visual, "modulate:a", 0.3, 0.1) 

func _check_enemy_contact():
	if is_dodging:
		return 
				
	super._check_enemy_contact()

func _swing_sword():
	if is_swinging or is_blocking or is_exhausted: return # Can't attack while blocking or exhausted
	
	is_swinging = true
	# Deduct stamina
	if not debug_invulnerable:
		stamina -= 30.0
	StatBus.stamina_changed.emit(stamina, max_stamina)
	
	if AudioManager:
		AudioManager.play_sword_swing()
	
	# Visual customization for Warrior: hide generic sword visuals
	sword_sprite.visible = false
	slash_vfx.visible = false
	
	# Play custom animation
	sprite.play("s_attack")
	
	# Direction handling
	var mouse_pos = get_global_mouse_position()
	var dir = (mouse_pos - global_position).normalized()
	if dir.x > 0:
		sprite.flip_h = false
	elif dir.x < -0.1:
		sprite.flip_h = true
		
	# Point the hitbox pivot towards mouse
	sword_pivot.rotation = dir.angle()
	
	# Brief delay to allow animation to wind up (anticipation)
	await get_tree().create_timer(0.1).timeout
	if not is_inside_tree(): return
	
	# Show the hitbox visual
	if hitbox_visual:
		hitbox_visual.visible = true
	
	# Robust Hit Detection
	sword_area.monitoring = true
	# Yield one physics frame to allow engine to populate overlaps
	await get_tree().get_root().get_tree().physics_frame
	if not is_inside_tree(): return
	
	var hit_enemies = []
	var check_duration = 0.15 # 150ms window of active hit
	var timer = 0.0
	
	while timer < check_duration:
		var bodies = sword_area.get_overlapping_bodies()
		for body in bodies:
			if (body.is_in_group("enemies") or body.is_in_group("destructible")) and not hit_enemies.has(body):
				hit_enemies.append(body)
				var dmg_data = get_damage_data(base_melee_damage)
				
				if body.has_method("take_damage"):
					body.take_damage(dmg_data.damage)
					apply_screenshake(7.0, 0.2)
					if StatBus:
						StatBus.spawn_text.emit(body.global_position, dmg_data.text, dmg_data.color, dmg_data.is_crit)
						if not body.is_in_group("destructible"):
							StatBus.spawn_blood.emit(body.global_position, dmg_data.damage)
				
				if body.has_method("knockback"):
					var kb_dir = (body.global_position - global_position).normalized()
					body.knockback(kb_dir, 180.0)
		
		await get_tree().process_frame
		if not is_inside_tree(): return
		timer += get_process_delta_time()
	
	sword_area.monitoring = false
	
	# Hide the hitbox visual
	if hitbox_visual:
		var tween = create_tween()
		tween.tween_property(hitbox_visual, "modulate:a", 0.0, 0.1)
		tween.tween_callback(func(): 
			hitbox_visual.visible = false
			hitbox_visual.modulate.a = 0.4 # Reset for next attack
		)
	
	# Finish animation wait
	if sprite.is_playing() and sprite.animation == "s_attack":
		await sprite.animation_finished
	
	is_swinging = false

func _shoot():
	if ammo < 1.0 or is_blocking or is_exhausted or is_swinging: return
	
	super._shoot()
	
	# Trigger attack animation and protect it from being overwritten by walk/idle
	is_swinging = true
	if sprite.sprite_frames.has_animation("attack"):
		sprite.play("attack")
		
	# Flip sprite based on mouse position
	var mouse_pos = get_global_mouse_position()
	var dir = (mouse_pos - global_position).normalized()
	if dir.x > 0:
		sprite.flip_h = false
	elif dir.x < -0.1:
		sprite.flip_h = true
		
	# Brief delay for the throw visual before allowing movement animations to resume
	# We don't await the full animation_finished to keep shooting responsive
	await get_tree().create_timer(0.2).timeout
	is_swinging = false
