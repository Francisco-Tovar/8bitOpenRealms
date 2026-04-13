extends CharacterBody2D
class_name Player

@export var base_speed: float = 100.0
@export var dodge_speed: float = 300.0
@export var dodge_duration: float = 0.2

var is_dodging: bool = false
var dodge_timer: float = 0.0
var dodge_direction: Vector2 = Vector2.ZERO

var stamina: float = 100.0
var max_stamina: float = 100.0
var stamina_regen: float = 30.0 # per second
var dodge_cost: float = 40.0

var ammo: float = 20.0
var max_ammo: float = 20.0
var ammo_regen_rate: float = 1.0 # 1 per second

var hp: float = 100.0
var max_hp: float = 100.0
var gold: int = 0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var sword_pivot: Node2D = $SwordPivot
@onready var sword_area: Area2D = $SwordPivot/SwordArea
@onready var slash_sprite: Sprite2D = $SwordPivot/SwordArea/SlashSprite

var is_swinging: bool = false

func _ready():
	add_to_group("player")
	StatBus.hp_changed.emit(hp, max_hp)
	StatBus.gold_changed.emit(gold)
	StatBus.ammo_changed.emit(ammo, max_ammo)

func _process(delta: float) -> void:
	# Regenerate Stamina
	var old_stamina = stamina
	stamina = min(max_stamina, stamina + stamina_regen * delta)
	if stamina != old_stamina:
		StatBus.stamina_changed.emit(stamina, max_stamina)
	
	# Regenerate Ammo
	if ammo < max_ammo:
		var old_ammo_floor = floor(ammo)
		ammo = min(max_ammo, ammo + ammo_regen_rate * delta)
		if floor(ammo) != old_ammo_floor:
			StatBus.ammo_changed.emit(ammo, max_ammo)

func take_damage(amount: float):
	hp = max(0.0, hp - amount)
	StatBus.hp_changed.emit(hp, max_hp)
	
	AudioManager.play_hit()
	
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
	hp = min(max_hp, hp + amount)
	StatBus.hp_changed.emit(hp, max_hp)

func collect_gold(amount: int):
	gold += amount
	StatBus.gold_changed.emit(gold)
	AudioManager.play_pickup()

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("shoot"):
		_shoot()
	if Input.is_action_just_pressed("shoot_secondary") and stamina >= 30.0 and not is_swinging:
		_swing_sword()
		
	if is_dodging:
		dodge_timer -= delta
		velocity = dodge_direction * dodge_speed
		if dodge_timer <= 0.0:
			is_dodging = false
	else:
		var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		velocity = input_dir.normalized() * base_speed
		
		# Update Animations
		if velocity.length() > 0:
			sprite.play("walk")
		else:
			sprite.play("idle")
			
		if Input.is_action_just_pressed("dodge") and input_dir != Vector2.ZERO and stamina >= dodge_cost:
			stamina -= dodge_cost
			is_dodging = true
			dodge_timer = dodge_duration
			dodge_direction = input_dir.normalized()
			AudioManager.play_dash()
			
	move_and_slide()
	
	# Flip sprite based on movement (only if not shooting)
	if not Input.is_action_pressed("shoot") and not Input.is_action_pressed("shoot_secondary"):
		if velocity.x > 0:
			sprite.flip_h = false
		elif velocity.x < 0:
			sprite.flip_h = true
	
	if WorldManager and WorldManager.has_method("update_grid"):
		WorldManager.update_grid(global_position)

func _swing_sword():
	is_swinging = true
	stamina -= 30.0
	StatBus.stamina_changed.emit(stamina, max_stamina)
	
	var mouse_pos = get_global_mouse_position()
	var base_dir = (mouse_pos - global_position).normalized()
	
	# Initial Rotation
	sword_pivot.rotation = base_dir.angle()
	
	# Animation
	slash_sprite.visible = true
	slash_sprite.modulate.a = 1.0
	slash_sprite.scale = Vector2(0.5, 0.5)
	
	# Hit tracking to avoid double-hitting the same enemy in one swing
	var hit_enemies = []
	
	var tween = create_tween().set_parallel(true)
	# Sweep 180 degrees (from -90 to +90 relative to mouse)
	sword_pivot.rotation -= PI/2.0
	tween.tween_property(sword_pivot, "rotation", sword_pivot.rotation + PI, 0.15)
	tween.tween_property(slash_sprite, "scale", Vector2(1.5, 1.5), 0.1)
	tween.tween_property(slash_sprite, "modulate:a", 0.0, 0.2).set_delay(0.1)
	
	# Active collision window
	sword_area.monitoring = true
	
	# We poll for overlaps during the swing
	var timer = 0.0
	while timer < 0.15:
		var bodies = sword_area.get_overlapping_bodies()
		for body in bodies:
			if body.is_in_group("enemies") and not hit_enemies.has(body):
				hit_enemies.append(body)
				if body.has_method("take_damage"):
					body.take_damage(60.0)
		
		await get_tree().process_frame
		timer += get_process_delta_time()
	
	sword_area.monitoring = false
	slash_sprite.visible = false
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
		BulletManager.spawn_bullet(global_position, dir, 200.0, true, 2.0)

