extends Node2D
class_name CampSpot
## Something at the camp the hero can use with a click: shows its name (InteractPrompt),
## stands solid in the way, and reports back through `used`. Drawn at four times its art size.

signal used

var title := ""
var verb := "" # What a click does, e.g. "open"
var reach := 52.0
var body := Sprite2D.new()
var click_area := Rect2() # In art pixels around the feet; empty for the size of the art
var shadow := Vector2.ZERO # Middle and half width of the shadow under it
var top := 0.0 # Height of the name tag over the ground; 0 for the height of the art
var seconds_per_frame := 0.0 # For art that moves by itself
var _time := 0.0

## `solid`: size of the obstacle at its feet, or zero for none.
func setup(texture: Texture2D, spot_title: String, spot_verb: String, solid: Vector2, frames: int = 1) -> void:
	title = spot_title
	verb = spot_verb
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2(4.0, 4.0)
	body.texture = texture
	body.hframes = frames
	if texture:
		body.position = Vector2(0, 10.0 - texture.get_height() / 2.0)
	add_child(body)
	if solid != Vector2.ZERO:
		var obstacle := StaticBody2D.new()
		obstacle.collision_layer = 1
		obstacle.collision_mask = 0
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = solid
		obstacle.position = Vector2(0, 4)
		obstacle.add_child(shape)
		add_child(obstacle)

func _ready() -> void:
	add_to_group("prompts")
	set_process(seconds_per_frame > 0.0)

func _process(delta: float) -> void:
	_time += delta
	body.frame = int(_time / seconds_per_frame) % body.hframes

func _draw() -> void:
	draw_set_transform(Vector2(shadow.x, 9), 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, shadow.y, Color(0, 0, 0, 0.4))

## A soft light that is added on top of what lies below it.
static func make_glow(color: Color, width: int) -> Sprite2D:
	var fade := Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color.r, color.g * 0.7, color.b * 0.4, 0.0))
	var disc := GradientTexture2D.new()
	disc.gradient = fade
	disc.width = width
	disc.height = width
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(0.5, 0.0)
	var glow := Sprite2D.new()
	glow.texture = disc
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	return glow

func prompt() -> PackedStringArray:
	return [title, "Click to " + verb]

func prompt_spot() -> Vector2:
	if top == 0.0:
		top = body.texture.get_height() - 4.0 if body.texture else 14.0
	return to_global(Vector2(0, 2.0 - top))

func shows_prompt_to(player: PlayerBase) -> bool:
	return to_local(player.global_position).length() < reach * 2.0

func is_in_reach_of(player: PlayerBase) -> bool:
	return player != null and to_local(player.global_position).length() <= reach

func is_clickable_at(point: Vector2) -> bool:
	var area := click_area
	if not area.has_area() and body.texture:
		var width := float(body.texture.get_width()) / body.hframes
		var height := top if top > 0.0 else float(body.texture.get_height())
		area = Rect2(-width / 2.0, 10.0 - height, width, height)
	return area.has_point(to_local(point))

func use() -> void:
	used.emit()

func highlight(on: bool) -> void:
	body.self_modulate = Color(1.3, 1.3, 1.3) if on else Color.WHITE
