extends CharacterBody2D
class_name PlayerBase

# --- BASE STATS (Scalable) ---
@export var move_speed: float = 100.0
@export var max_hp: float = 150.0
@export var hp: float = 150.0
@export var max_stamina: float = 100.0
@export var stamina: float = 100.0
@export var max_ammo: float = 20.0
@export var ammo: float = 20.0
@export var crit_chance: float = 0.10
@export var crit_damage: float = 1.5 # 150% damage by default

# --- PROGRESSION STATS ---
@export var level: int = 1
@export var exp: float = 0.0
@export var exp_required: float = 100.0

# --- COMBAT STATS (Scalable) ---
@export var base_melee_damage: float = 35.0
@export var base_ranged_damage: float = 20.0

# --- ABILITY CONFIG (DASH/DODGE) ---
@export var has_dodge_ability: bool = true # Knight/Warrior have it, others might not
@export var dodge_speed: float = 300.0
@export var dodge_duration: float = 0.2
@export var dodge_cost: float = 40.0

@export var can_shoot: bool = true
@export var can_melee: bool = true

var is_dodging: bool = false
var dodge_timer: float = 0.0
var dodge_direction: Vector2 = Vector2.ZERO

var stamina_regen: float = 30.0 # per second
var ammo_regen_rate: float = 1.0 # 1 per second
var gold: int = 0
var debug_invulnerable: bool = false
var iframe_timer: float = 0.0
var iframe_duration: float = 0.6
var knockback_velocity: Vector2 = Vector2.ZERO
var knockback_timer: float = 0.0
var last_chunk_pos: Vector2i = Vector2i(-999, -999)


# Node References

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var sword_pivot: Node2D = $SwordPivot
@onready var sword_area: Area2D = $SwordPivot/SwordArea
@onready var slash_vfx: Polygon2D = $SwordPivot/SwordArea/SlashVFX
@onready var sword_sprite: Sprite2D = $SwordPivot/SwordArea/SwordSprite
@onready var camera: Camera2D = $Camera2D

var is_swinging: bool = false
var _swing_direction: int = 1 # 1 for CW, -1 for CCW

var perks: Array[Dictionary] = []

func _ready():
	add_to_group("player")
	StatBus.hp_changed.emit(hp, max_hp)
	StatBus.gold_changed.emit(gold)
	StatBus.ammo_changed.emit(ammo, max_ammo)
	if WorldManager:
		WorldManager.update_grid.call_deferred(global_position)
	
	# Initial broadcast of perks (wait 1 frame for UI connection)
	await get_tree().process_frame
	StatBus.perks_updated.emit(perks)

func _process(delta: float) -> void:
	# Regenerate Stamina (only if not blocking)
	var old_stamina = stamina
	if not is_blocking:
		stamina = min(max_stamina, stamina + stamina_regen * delta)
	
	if stamina != old_stamina:
		StatBus.stamina_changed.emit(stamina, max_stamina)
	
	# Regenerate Ammo
	if ammo < max_ammo:
		var old_ammo_floor = floor(ammo)
		ammo = min(max_ammo, ammo + ammo_regen_rate * delta)
		if floor(ammo) != old_ammo_floor:
			StatBus.ammo_changed.emit(ammo, max_ammo)

var healing_multiplier: float = 1.0
var ranged_damage_multiplier: float = 1.0

func take_damage(amount: float, source_pos: Vector2 = Vector2.ZERO, should_knockback: bool = true):
	if debug_invulnerable or iframe_timer > 0 or is_dodging: return
	
	hp -= amount
	iframe_timer = iframe_duration
	
	# Knockback when hit (if enabled)
	if should_knockback and source_pos != Vector2.ZERO:
		var dir = (global_position - source_pos).normalized()
		apply_knockback(dir, 200.0)
		
	apply_screenshake(4.0, 0.2)
	if StatBus:
		StatBus.hp_changed.emit(hp, max_hp)
		StatBus.spawn_text.emit(global_position, str(int(amount)), Color.RED, false)
	if hp <= 0:
		StatBus.session_fail.emit()
		queue_free()
	
	# Blink Effect
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(10, 10, 10, 1), 0.05) # Flash white/bright
	tween.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.05)
	if hp <= 0:
		if BulletManager:
			BulletManager.bullets.clear()
		if StatBus:
			StatBus.session_fail.emit()

func heal(amount: float):
	var final_amount = amount * healing_multiplier
	hp = min(max_hp, hp + final_amount)
	StatBus.hp_changed.emit(hp, max_hp)
	if StatBus:
		StatBus.spawn_text.emit(global_position, "+" + str(int(final_amount)), Color.GREEN, false)

func gain_exp(amount: float):
	exp += amount
	while exp >= exp_required:
		exp -= exp_required
		level_up()
	
	StatBus.exp_changed.emit(exp, exp_required)
	StatBus.spawn_text.emit(global_position, "+" + str(int(amount)) + " XP", Color.DEEP_SKY_BLUE, false)

func level_up():
	level += 1
	# Curve: exp_required increases exponentially
	exp_required = floor(100.0 * pow(level, 1.35))
	
	# AGGRESSIVE PERCENTAGE SCALING (+20% HP, +25% Melee Dmg, +20% Ranged Dmg)
	max_hp *= 1.20
	hp = max_hp
	base_melee_damage *= 1.25
	base_ranged_damage *= 1.20
	
	StatBus.hp_changed.emit(hp, max_hp)
	StatBus.leveled_up.emit(level)
	StatBus.spawn_text.emit(global_position, "LEVEL UP: " + str(level), Color.GOLD, true)

func debug_change_level(delta: int):
	if delta > 0:
		level_up()
	else:
		if level <= 1: return
		level -= 1
		exp_required = floor(100.0 * pow(level, 1.4))
		max_hp -= 10.0
		hp = min(hp, max_hp)
		base_melee_damage -= 5.0
		base_ranged_damage -= 2.0
		StatBus.hp_changed.emit(hp, max_hp)
		StatBus.leveled_up.emit(level)
		StatBus.exp_changed.emit(exp, exp_required)
		StatBus.spawn_text.emit(global_position, "LVL DOWN: " + str(level), Color.SILVER, true)


func collect_gold(amount: int):
	gold += amount
	StatBus.gold_changed.emit(gold)
	AudioManager.play_pickup()

# Unified Damage Helper
func get_damage_data(base_val: float, variance: float = 0.1) -> Dictionary:
	var base = base_val * randf_range(1.0 - variance, 1.0 + variance)
	var is_crit = randf() < crit_chance
	var final = base
	if is_crit:
		final = base * crit_damage
	final = max(0.1, final)
	
	return {
		"damage": final,
		"is_crit": is_crit,
		"color": Color.DARK_RED if is_crit else Color.WHITE,
		"text": str(int(final)) + ("!" if is_crit else "")
	}

func apply_screenshake(intensity: float, duration: float):
	if not camera: return
	
	var tween = create_tween()
	for i in range(int(duration / 0.05)):
		var offset = Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity))
		tween.tween_property(camera, "offset", offset, 0.05)
	
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.05)

var is_blocking: bool = false

func _physics_process(delta: float) -> void:
	if can_shoot and Input.is_action_just_pressed("shoot"):
		_shoot()
	if can_melee and Input.is_action_just_pressed("shoot_secondary") and (stamina >= 30.0 or debug_invulnerable) and not is_swinging:
		_swing_sword()
		
	if is_dodging:
		dodge_timer -= delta
		velocity = dodge_direction * dodge_speed
		if dodge_timer <= 0.0:
			is_dodging = false
	else:
		var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		velocity = input_dir.normalized() * move_speed
		
		# Update Animations
		if not is_swinging and not is_dodging and not is_blocking:
			if velocity.length() > 0:
				sprite.play("walk")
			else:
				sprite.play("idle")
			
		# [FIX] Resposive Sprite Flip based on movement (only if not shooting)
		if not Input.is_action_pressed("shoot") and not Input.is_action_pressed("shoot_secondary"):
			if velocity.x > 0.1:
				sprite.flip_h = false
			elif velocity.x < -0.1:
				sprite.flip_h = true

		if has_dodge_ability and Input.is_action_just_pressed("dodge") and input_dir != Vector2.ZERO and (stamina >= dodge_cost or debug_invulnerable):
			_perform_dodge(input_dir)
			
	# Apply Knockback if active
	if knockback_timer > 0:
		knockback_timer -= delta
		velocity = knockback_velocity
		
	move_and_slide()
	
	# CONTINUOUS WORLD LOADING: Update grid whenever we cross into a new chunk
	var current_chunk = Vector2i(floor(global_position.x / 256.0), floor(global_position.y / 256.0))
	if current_chunk != last_chunk_pos:
		last_chunk_pos = current_chunk
		if WorldManager and WorldManager.has_method("update_grid"):
			WorldManager.update_grid(global_position)
	
	# Contact Damage Detection
	if iframe_timer > 0:
		iframe_timer -= delta
		modulate.a = 0.5 if Engine.get_frames_drawn() % 4 < 2 else 1.0 # Flash
	else:
		modulate.a = 1.0
		_check_enemy_contact()

func _perform_dodge(direction: Vector2):
	if not debug_invulnerable:
		stamina -= dodge_cost
	is_dodging = true
	dodge_timer = dodge_duration
	dodge_direction = direction.normalized()
	if AudioManager:
		AudioManager.play_dash()

func _check_enemy_contact():
	# Simple contact check via slide collisions
	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()
		if collider and collider.is_in_group("enemies"):
			# ALWAYS apply knockback to both on contact
			var kb_dir = (global_position - collider.global_position).normalized()
			apply_knockback(kb_dir, 200.0)
			
			if collider.has_method("knockback"):
				collider.knockback(-kb_dir, 100.0)
				
			# Only take damage if not in IFrames/GodMode
			if not debug_invulnerable and iframe_timer <= 0:
				var dmg = randf_range(5, 10)
				take_damage(dmg, collider.global_position, false)
				
			break # Only one contact resolution per frame

func apply_knockback(dir: Vector2, force: float):
	knockback_velocity = dir * force
	knockback_timer = 0.15 # Brief moment of loss of control

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			debug_invulnerable = !debug_invulnerable
			var msg = "INVULNERABILITY: " + ("ON" if debug_invulnerable else "OFF")
			print(msg)
			if StatBus:
				StatBus.spawn_text.emit(global_position, msg, Color.YELLOW, true)
				StatBus.artifact_equipped.emit(debug_invulnerable)
		
		# Level Management (only while invulnerable)
		if debug_invulnerable:
			if event.keycode == KEY_PLUS or event.keycode == KEY_KP_ADD:
				debug_change_level(1)
			elif event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
				debug_change_level(-1)

func _swing_sword():
	is_swinging = true
	if not debug_invulnerable:
		stamina -= 30.0
	StatBus.stamina_changed.emit(stamina, max_stamina)
	
	if AudioManager:
		AudioManager.play_sword_swing()
	
	var mouse_pos = get_global_mouse_position()
	var base_angle = (mouse_pos - global_position).angle()
	
	# Alternate direction
	_swing_direction *= -1
	
	# Start at -90 relative to mouse based on direction
	var start_angle = base_angle - (PI/2.0 * _swing_direction)
	var end_angle = base_angle + (PI/2.0 * _swing_direction)
	
	sword_pivot.rotation = start_angle
	
	# Flip the VFX to match direction (so the crescent points along the arc)
	sword_area.scale.y = float(_swing_direction)
	
	# Animation
	slash_vfx.visible = true
	sword_sprite.visible = true
	slash_vfx.modulate.a = 0.4
	sword_sprite.modulate.a = 1.0
	slash_vfx.scale = Vector2(0.3, 0.3) # Start smaller
	
	# Hit tracking
	var hit_enemies = []
	
	var tween = create_tween().set_parallel(true)
	# Sweep 180 degrees
	tween.tween_property(sword_pivot, "rotation", end_angle, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(slash_vfx, "scale", Vector2(1.5, 1.5), 0.2)
	tween.tween_property(slash_vfx, "modulate:a", 0.0, 0.3).set_delay(0.2)
	tween.tween_property(sword_sprite, "modulate:a", 0.0, 0.2).set_delay(0.2)
	
	# Active collision window
	sword_area.monitoring = true
	
	# We poll for overlaps during the 0.3s swing
	var timer = 0.0
	while timer < 0.3:
		if not is_inside_tree(): return
		var bodies = sword_area.get_overlapping_bodies()
		for body in bodies:
			if (body.is_in_group("enemies") or body.is_in_group("destructible")) and not hit_enemies.has(body):
				hit_enemies.append(body)
				
				var dmg_data = get_damage_data(base_melee_damage)
				
				if body.has_method("take_damage"):
					body.take_damage(dmg_data.damage)
					apply_screenshake(6.0, 0.15) # Increased shake on hit as requested
					if StatBus:
						StatBus.spawn_text.emit(body.global_position, dmg_data.text, dmg_data.color, dmg_data.is_crit)
						if not body.is_in_group("destructible"):
							StatBus.spawn_blood.emit(body.global_position, dmg_data.damage)
						
				if body.has_method("knockback"):
					var kb_dir = (body.global_position - global_position).normalized()
					body.knockback(kb_dir, 150.0)
		
		await get_tree().process_frame
		if not is_inside_tree(): return
		timer += get_process_delta_time()
	
	sword_area.monitoring = false
	slash_vfx.visible = false
	sword_sprite.visible = false
	is_swinging = false

func _shoot():
	if ammo < 1.0: return
	
	var mouse_pos = get_global_mouse_position()
	var dir = (mouse_pos - global_position).normalized()
	
	# Face mouse when shooting
	if dir.x > 0:
		sprite.flip_h = false
	elif dir.x < 0:
		sprite.flip_h = true

	if BulletManager:
		ammo -= 1.0
		StatBus.ammo_changed.emit(ammo, max_ammo)
		AudioManager.play_player_shoot()
		
		var dmg_data = get_damage_data(base_ranged_damage)
		var final_damage = dmg_data.damage * ranged_damage_multiplier
		BulletManager.spawn_bullet(global_position, dir, 200.0, true, 2.0, final_damage, null, dmg_data.is_crit)
