extends Node2D
class_name VendorNPC
## The merchant, a shady dealer behind his stall. Click him to trade.
## He is found at the camp only. His stock stays the same until the next run.

const REACH := 52.0
const NAME_RANGE := 110.0
const ART := "res://src/Assets/World/npc/"

var stock: Array[Dictionary] = [] # Filled and sold by VendorPanel
var _body: Sprite2D
var _eyes: Sprite2D
var _time := 0.0

func _ready() -> void:
	add_to_group("vendors")
	add_to_group("prompts")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body = Sprite2D.new()
	_body.texture = load(ART + "merchant.png")
	_body.position = Vector2(0, -15)
	add_child(_body)
	# Only his eyes show under the hood; they catch what light there is
	_eyes = Sprite2D.new()
	_eyes.texture = load(ART + "merchant_eyes.png")
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_eyes.material = glow
	_body.add_child(_eyes)
	var stall := Sprite2D.new()
	stall.texture = load(ART + "stall.png")
	stall.position = Vector2(0, -2)
	add_child(stall)

	var solid := StaticBody2D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(38, 18)
	shape.shape = rect
	solid.position = Vector2(0, 0)
	solid.add_child(shape)
	add_child(solid)

func _draw() -> void:
	draw_set_transform(Vector2(0, 11), 0.0, Vector2(1.0, 0.3))
	for ring in 4: # Gloom gathers around him
		draw_circle(Vector2.ZERO, 38.0 - 6.0 * ring, Color(0, 0, 0, 0.17))

func _process(delta: float) -> void:
	_time += delta
	_body.position.y = -15.0 if fmod(_time, 2.6) < 1.5 else -14.0
	_eyes.visible = fmod(_time, 3.7) > 0.14
	var player := _player()
	if player == null:
		return
	# He watches whoever comes near, and otherwise keeps glancing over his shoulder
	var glance := signf(to_local(player.global_position).x) if to_local(player.global_position).length() < NAME_RANGE else signf(sin(_time * 0.9))
	_eyes.position.x = glance
	var world := get_parent() as CanvasItem
	if world and not world.y_sort_enabled:
		z_index = 1 if player.global_position.y < global_position.y else -1

func _player() -> PlayerBase:
	return get_tree().get_first_node_in_group("player") as PlayerBase

func prompt() -> PackedStringArray:
	return ["Shady Dealer", "Click to trade"]

func prompt_spot() -> Vector2:
	return to_global(Vector2(0, -34))

func shows_prompt_to(player: PlayerBase) -> bool:
	return to_local(player.global_position).length() < NAME_RANGE

func is_in_reach_of(player: PlayerBase) -> bool:
	return player != null and to_local(player.global_position).length() <= REACH

func is_clickable_at(point: Vector2) -> bool:
	return Rect2(-21, -32, 42, 44).has_point(to_local(point))

func use() -> void:
	StatBus.vendor_opened.emit(self)

func highlight(on: bool) -> void:
	_body.self_modulate = Color(1.5, 1.5, 1.5) if on else Color.WHITE
