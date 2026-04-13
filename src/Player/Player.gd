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
	if not Input.is_action_pressed("shoot"):
		if velocity.x > 0:
			sprite.flip_h = false
		elif velocity.x < 0:
			sprite.flip_h = true
	
	if WorldManager and WorldManager.has_method("update_grid"):
		WorldManager.update_grid(global_position)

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
