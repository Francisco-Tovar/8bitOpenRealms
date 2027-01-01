extends Area2D

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var portal_light: PointLight2D = get_node_or_null("PointLight2D")

var _time: float = 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2(1.0, 1.0)
	if sprite:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("portals")
	add_to_group("prompts")
	_spawn_soul_motes()
	AudioManager.play("portal")
	print("ExtractionPortal: Ready.")

func _process(delta: float) -> void:
	_time += delta
	if portal_light:
		portal_light.energy = 1.15 + sin(_time * 2.8) * 0.25
		portal_light.texture_scale = 1.85 + sin(_time * 2.1 + 0.7) * 0.16
	queue_redraw()

func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * 3.2)

	# Outer softly glowing cyan rune circle
	var outer_r: float = 20.0 + sin(_time * 2.4) * 1.1
	draw_arc(Vector2.ZERO, outer_r, 0.0, TAU, 36, Color(0.30, 0.90, 1.0, 0.42 + pulse * 0.22), 1.4, false)

	# Rotating golden geometric diamond / square sigil
	var sq_r: float = 17.5
	var sq_pts: PackedVector2Array = PackedVector2Array()
	for i in range(5):
		var ang: float = _time * 0.9 + float(i % 4) * (TAU / 4.0)
		sq_pts.append(Vector2(cos(ang), sin(ang)) * sq_r)
	draw_polyline(sq_pts, Color(0.96, 0.82, 0.36, 0.55 + pulse * 0.25), 1.2, false)

	# Counter-rotating inner cyan star / triangle sigil
	var tri_r: float = 13.5
	var tri_pts: PackedVector2Array = PackedVector2Array()
	for i in range(4):
		var ang: float = -_time * 1.45 + float(i % 3) * (TAU / 3.0)
		tri_pts.append(Vector2(cos(ang), sin(ang)) * tri_r)
	draw_polyline(tri_pts, Color(0.45, 0.96, 1.0, 0.62 + pulse * 0.22), 1.1, false)

	# Orbiting rune tick arcs (4 cardinal golden dashes)
	for i in range(4):
		var base_ang: float = _time * 0.55 + float(i) * (TAU / 4.0)
		draw_arc(Vector2.ZERO, 22.8, base_ang - 0.22, base_ang + 0.22, 6, Color(1.0, 0.86, 0.45, 0.68), 1.5, false)

	# Pulsing bright arcane beacon core
	var core_r: float = 3.2 + pulse * 2.0
	draw_circle(Vector2.ZERO, core_r + 2.4, Color(0.28, 0.88, 1.0, 0.28 + pulse * 0.16))
	draw_circle(Vector2.ZERO, core_r, Color(0.82, 0.99, 1.0, 0.65 + pulse * 0.25))

func _spawn_soul_motes() -> void:
	var motes: CPUParticles2D = CPUParticles2D.new()
	motes.name = "SoulMotes"
	motes.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	motes.amount = 14
	motes.lifetime = 1.8
	motes.preprocess = 0.8
	motes.randomness = 0.45
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	motes.emission_sphere_radius = 14.0
	motes.direction = Vector2(0.0, -1.0)
	motes.spread = 20.0
	motes.gravity = Vector2(0.0, -16.0)
	motes.initial_velocity_min = 6.0
	motes.initial_velocity_max = 18.0
	motes.scale_amount_min = 1.2
	motes.scale_amount_max = 2.6

	var color_ramp: Gradient = Gradient.new()
	color_ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.78, 1.0])
	color_ramp.colors = PackedColorArray([
		Color(0.85, 1.0, 1.0, 0.95),
		Color(0.32, 0.92, 1.0, 0.85),
		Color(0.95, 0.82, 0.42, 0.48),
		Color(0.18, 0.65, 0.90, 0.0)
	])
	motes.color_ramp = color_ramp
	add_child(motes)

# --- Going home is a choice: walk up and click it ---

const REACH := 44.0
var _used := false

func prompt() -> PackedStringArray:
	return ["The Way Home", "Click to bring %d embers to the camp" % WorldManager.embers]

func prompt_spot() -> Vector2:
	return global_position + Vector2(0, -30)

func shows_prompt_to(player: PlayerBase) -> bool:
	return global_position.distance_to(player.global_position) < REACH * 2.0

func is_in_reach_of(player: PlayerBase) -> bool:
	return player != null and global_position.distance_to(player.global_position) <= REACH

## Clicks from further away are blows at the enemy.
func is_clickable_at(point: Vector2) -> bool:
	return point.distance_to(global_position) <= 24.0 and is_in_reach_of(get_tree().get_first_node_in_group("player") as PlayerBase)

func use() -> void:
	var player := get_tree().get_first_node_in_group("player") as PlayerBase
	if player.is_dead or _used:
		return
	_used = true
	AudioManager.play("extract")
	StatBus.session_win.emit()

func highlight(on: bool) -> void:
	modulate = Color(1.3, 1.3, 1.3) if on else Color.WHITE
