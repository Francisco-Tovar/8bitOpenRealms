extends Node2D
class_name CampFire
## The fire in the middle of the camp, where embers are spent. What is spent feeds it: it grows from
## embers in the ash to a bonfire, one step for each of Camp.STAGES. Art: tools/build_fire_art.py.

const ART := preload("res://src/Assets/World/npc/camp_fire.png")
const FRAMES := 12
const FEET := 80.0 # Where the middle of the hearth is in a frame, in art pixels
const FPS := 12.0
const REACH := 230.0
## Half width of its ring of stones and height of the flames in art pixels, how far (world pixels) and
## how brightly it shines, how many sparks fly, how loudly it crackles
const LOOKS := [
	{"ring": 15.0, "tall": 10.0, "shine": 210.0, "bright": 0.7, "sparks": 3, "db": -16.0},
	{"ring": 17.0, "tall": 20.0, "shine": 330.0, "bright": 1.0, "sparks": 6, "db": -9.0},
	{"ring": 19.0, "tall": 32.0, "shine": 460.0, "bright": 1.3, "sparks": 10, "db": -5.0},
	{"ring": 23.0, "tall": 50.0, "shine": 620.0, "bright": 1.6, "sparks": 18, "db": -2.0},
	{"ring": 30.0, "tall": 72.0, "shine": 820.0, "bright": 1.9, "sparks": 34, "db": 1.0},
]

var body := Sprite2D.new()
var light := PointLight2D.new() # Brightens whoever stands near
var glow := CampSpot.make_glow(Color(1.0, 0.45, 0.13, 0.5), 256) # Warm light on the ground
var sound: AudioStreamPlayer # The crackling
var _stage := -1
var _time := 0.0
var _flare := 0.0 # 1 right after it has grown, then down to 0
var _hearth := CollisionPolygon2D.new()
var _sparks := _make_specks(Color(1.0, 0.72, 0.25), Color(0.75, 0.13, 0.05, 0.0), 1.6)
var _smoke := _make_specks(Color(0.42, 0.42, 0.46, 0.34), Color(0.3, 0.3, 0.34, 0.0), 3.4)

func _ready() -> void:
	add_to_group("prompts")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var shine := GradientTexture2D.new()
	shine.gradient = Gradient.new()
	shine.gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	shine.gradient.colors = PackedColorArray([Color(1.0, 0.62, 0.26), Color(0.62, 0.3, 0.1), Color(0.18, 0.07, 0.02), Color.BLACK])
	shine.width = 128
	shine.height = 128
	shine.fill = GradientTexture2D.FILL_RADIAL
	shine.fill_from = Vector2(0.5, 0.5)
	shine.fill_to = Vector2(0.5, 0.0)
	light.texture = shine
	add_child(light)
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	(glow.material as CanvasItemMaterial).light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.z_index = -100 # Above the ground, below all that stands on it
	add_child(glow)

	body.texture = ART
	body.scale = Vector2(4, 4) # Like everything at the camp
	body.hframes = FRAMES
	body.vframes = LOOKS.size()
	body.offset = Vector2(0, ART.get_height() / float(LOOKS.size()) / 2.0 - FEET)
	body.material = CanvasItemMaterial.new()
	(body.material as CanvasItemMaterial).light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	add_child(body)
	_smoke.scale_amount_min = 6.0
	_smoke.scale_amount_max = 12.0
	add_child(_smoke)
	add_child(_sparks)

	var obstacle := StaticBody2D.new()
	obstacle.collision_mask = 0
	obstacle.add_child(_hearth)
	add_child(obstacle)
	refresh()

func _process(delta: float) -> void:
	_time += delta
	_flare = move_toward(_flare, 0.0, delta / 1.2)
	body.frame_coords = Vector2i(int(_time * FPS) % FRAMES, _stage)
	var flicker := 0.06 * sin(_time * 9.0) + 0.05 * sin(_time * 14.3 + 1.0) + 0.04 * sin(_time * 23.0)
	glow.scale = Vector2(1.0, 0.8) * LOOKS[_stage]["shine"] / 150.0 * (1.0 + flicker * 0.35 + 0.35 * _flare)
	glow.modulate.a = (0.34 + 0.32 * LOOKS[_stage]["bright"]) * (1.0 + flicker + 0.8 * _flare)
	light.energy = 0.45 * LOOKS[_stage]["bright"] * (1.0 + flicker + 1.3 * _flare)
	light.texture_scale = LOOKS[_stage]["shine"] / 64.0 * (1.0 + flicker * 0.35 + 0.35 * _flare)

## Shows how much it has been fed. True when it has just grown.
func refresh() -> bool:
	var stage := Camp.stage()
	if stage == _stage:
		return false
	var grown := _stage >= 0 and stage > _stage
	_stage = stage
	var look: Dictionary = LOOKS[stage]
	body.frame_coords = Vector2i(0, stage)
	var rim := PackedVector2Array()
	for i in 12:
		rim.append(Vector2.from_angle(TAU * i / 12.0) * Vector2(1.0, 0.46) * look["ring"] * 4.0)
	_hearth.set_deferred("polygon", rim)
	_sparks.amount = look["sparks"]
	_sparks.position.y = -look["tall"] * 1.6
	_sparks.emission_rect_extents = Vector2(look["ring"] * 1.7, look["tall"])
	_sparks.initial_velocity_min = 50.0 + look["tall"] * 1.5
	_sparks.initial_velocity_max = 90.0 + look["tall"] * 3.0
	_smoke.amount = 7
	_smoke.position.y = -look["tall"] * 4.0
	_smoke.emission_rect_extents = Vector2(look["ring"], 4.0)
	_smoke.initial_velocity_min = 26.0
	_smoke.initial_velocity_max = 48.0
	if sound:
		sound.volume_db = look["db"]
	if grown:
		_burst()
	return grown

func _burst() -> void:
	_flare = 1.0
	body.scale = Vector2(3.4, 5.2)
	create_tween().tween_property(body, "scale", Vector2(4, 4), 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var shower := _make_specks(Color(1.0, 0.86, 0.45), Color(0.8, 0.15, 0.05, 0.0), 1.5)
	shower.amount = 70
	shower.preprocess = 0.0
	shower.one_shot = true
	shower.explosiveness = 0.85
	shower.spread = 60.0
	shower.position.y = -30.0
	shower.emission_rect_extents = Vector2(LOOKS[_stage]["ring"] * 3.0, 14.0)
	shower.initial_velocity_min = 140.0
	shower.initial_velocity_max = 420.0
	shower.finished.connect(shower.queue_free)
	add_child(shower)
	AudioManager.play("ember")
	AudioManager.play("slam")

## Square specks that rise and fade.
static func _make_specks(from: Color, to: Color, seconds: float) -> CPUParticles2D:
	var specks := CPUParticles2D.new()
	specks.lifetime = seconds
	specks.lifetime_randomness = 0.4
	specks.preprocess = seconds
	specks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	specks.direction = Vector2.UP
	specks.spread = 16.0
	specks.gravity = Vector2(10.0, -14.0)
	specks.scale_amount_min = 4.0
	specks.scale_amount_max = 4.0
	specks.color_ramp = Gradient.new()
	specks.color_ramp.set_color(0, from)
	specks.color_ramp.set_color(1, to)
	specks.material = CanvasItemMaterial.new()
	(specks.material as CanvasItemMaterial).light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return specks

func prompt() -> PackedStringArray:
	return [Camp.STAGES[_stage]["name"], "Click to feed the fire"]

## Always above the flames, never over the hero in front of them. InteractPrompt keeps it on the screen.
func prompt_spot() -> Vector2:
	return global_position + Vector2(0, -maxf(80.0, LOOKS[_stage]["tall"] * 3.4 + 12.0))

func shows_prompt_to(player: PlayerBase) -> bool:
	return is_in_reach_of(player)

func is_in_reach_of(player: PlayerBase) -> bool:
	return player != null and global_position.distance_to(player.global_position) <= REACH

func is_clickable_at(point: Vector2) -> bool:
	var wide: float = LOOKS[_stage]["ring"] * 4.0
	var tall: float = maxf(LOOKS[_stage]["tall"] * 4.0, 60.0)
	return Rect2(-wide, -tall, wide * 2.0, tall + 60.0).has_point(point - global_position)

func use() -> void:
	StatBus.fire_opened.emit()

func highlight(on: bool) -> void:
	body.modulate = Color(1.2, 1.2, 1.2) if on else Color.WHITE
