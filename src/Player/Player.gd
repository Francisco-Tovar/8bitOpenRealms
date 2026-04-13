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

var ammo: float = 6.0
var max_ammo: float = 6.0
var ammo_regen_rate: float = 1.0 # 1 per second

@onready var sprite: Sprite2D = $Sprite2D
@onready var stamina_bar: ProgressBar = $StaminaBar
@onready var ammo_container: HBoxContainer = $AmmoContainer

func _ready():
	add_to_group("player")
	# Create 6 pips for ammo
	for i in range(6):
		var tr = TextureRect.new()
		tr.texture = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0114.png")
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.custom_minimum_size = Vector2(6, 6)
		ammo_container.add_child(tr)

func _process(delta: float) -> void:
	# Regenerate Stamina
	stamina = min(max_stamina, stamina + stamina_regen * delta)
	stamina_bar.value = stamina
	
	# Regenerate Ammo
	if ammo < max_ammo:
		ammo = min(max_ammo, ammo + ammo_regen_rate * delta)
	
	# Update Pips
	var current_ammo = floor(ammo)
	for i in range(ammo_container.get_child_count()):
		ammo_container.get_child(i).visible = (i < current_ammo)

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
		
		if Input.is_action_just_pressed("dodge") and input_dir != Vector2.ZERO and stamina >= dodge_cost:
			stamina -= dodge_cost
			is_dodging = true
			dodge_timer = dodge_duration
			dodge_direction = input_dir.normalized()
			AudioManager.play_tactile_clack()
			
	move_and_slide()
	
	# Flip sprite based on movement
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
		BulletManager.spawn_bullet(global_position, dir, 200.0, true, 2.0)
