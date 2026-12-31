extends Node2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var light: PointLight2D = $PointLight2D

var _phase: float = 0.0
var _time: float = 0.0
var _base_energy: float = 1.15
var _base_scale: float = 2.6

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var pos_hash: int = abs(hash(Vector2i(int(position.x), int(position.y))))
	_phase = float(pos_hash % 628) * 0.01

	if sprite:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Deterministic start frame from position so chunk loading never advances global RNG
		sprite.frame = pos_hash % 3
		sprite.play("burn")

	if light:
		light.color = Color(1.0, 0.72, 0.36, 1.0)
		_base_energy = light.energy
		_base_scale = light.texture_scale

	_spawn_embers()

func _process(delta: float) -> void:
	_time += delta
	if not light:
		return
	# Smooth organic multi-sine flicker (never uses global RNG)
	var t: float = _time + _phase
	var flicker: float = sin(t * 7.3) * 0.07 + sin(t * 13.7 + 1.1) * 0.04 + sin(t * 2.9 + 2.4) * 0.05
	light.energy = _base_energy + flicker
	light.texture_scale = _base_scale + (sin(t * 5.1 + 0.6) * 0.12 + sin(t * 11.3) * 0.06)

func _spawn_embers() -> void:
	var embers: CPUParticles2D = CPUParticles2D.new()
	embers.name = "EmberSparks"
	embers.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	embers.position = Vector2(0.0, -7.0)
	embers.amount = 6
	embers.lifetime = 1.25
	embers.preprocess = 0.6
	embers.explosiveness = 0.0
	embers.randomness = 0.5
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(2.5, 1.5)
	embers.direction = Vector2(0.0, -1.0)
	embers.spread = 28.0
	embers.gravity = Vector2(0.0, -18.0)
	embers.initial_velocity_min = 8.0
	embers.initial_velocity_max = 18.0
	embers.damping_min = 4.0
	embers.damping_max = 10.0
	embers.scale_amount_min = 1.0
	embers.scale_amount_max = 2.0

	var color_ramp: Gradient = Gradient.new()
	color_ramp.offsets = PackedFloat32Array([0.0, 0.35, 0.75, 1.0])
	color_ramp.colors = PackedColorArray([
		Color(1.0, 0.92, 0.55, 0.95),
		Color(1.0, 0.62, 0.20, 0.88),
		Color(0.88, 0.32, 0.12, 0.55),
		Color(0.55, 0.18, 0.08, 0.0)
	])
	embers.color_ramp = color_ramp
	add_child(embers)
