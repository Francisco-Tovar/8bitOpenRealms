extends Sprite2D
class_name House
## A derelict house. It covers a solid block of cells plus the wall face below it; the chunk's own
## collision keeps everyone out. Pictures come from tools/build_town_art.gd at twice the world's pixel size.

const KINDS := ["slate", "clay", "thatch", "ruin", "chapel"]
const LIT_CHANCE := 0.22 # Somebody, or something, still burns a candle in there

static var _halo: GradientTexture2D

## Middle of the door and of each window in world pixels from the left; the art tool uses the same numbers.
static func door_x(cells: int) -> int:
	return (cells / 2) * 16 + 8

static func windows_x(cells: int) -> Array[int]:
	var found: Array[int] = []
	for i in cells:
		if absi(i * 16 + 8 - door_x(cells)) >= 24 or (cells == 4 and i == 0):
			found.append(i * 16 + 8)
	return found

func setup(cells: Rect2i, kind: int, dir: String, salt: int) -> void:
	texture = load("%shouse_%s_%dx%d.png" % [dir, KINDS[kind], cells.size.x, cells.size.y])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centered = false
	scale = Vector2(0.5, 0.5)
	# Sorted by its back wall: whoever walks behind the house is hidden by the roof
	position = cells.position * 16 + Vector2i(0, 3)
	offset = Vector2(0, -6)
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	flip_h = rng.randf() < 0.5
	if kind != 3 and rng.randf() < LIT_CHANCE:
		var windows := windows_x(cells.size.x)
		var x: int = windows[rng.randi() % windows.size()]
		if flip_h:
			x = cells.size.x * 16 - x
		var candle := Candle.new()
		candle.position = Vector2(x, cells.size.y * 16 - 4) * 2.0
		candle.scale = Vector2(2, 2)
		add_child(candle)
		candle.add_child(glow(Vector2(0, 6), 1.3))

static func glow(at: Vector2, size: float) -> PointLight2D:
	if _halo == null:
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color.WHITE, Color(0, 0, 0, 0)])
		_halo = GradientTexture2D.new()
		_halo.gradient = fade
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(1.0, 0.5)
		_halo.width = 64
		_halo.height = 64
	var light := PointLight2D.new()
	light.texture = _halo
	light.texture_scale = size
	light.color = Color(1.0, 0.66, 0.30)
	light.energy = 0.9
	light.position = at
	return light

class Candle extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(-3, -4, 6, 7), Color(1.0, 0.72, 0.30))
		draw_rect(Rect2(-1, -1, 2, 4), Color(1.0, 0.93, 0.66))
		draw_rect(Rect2(-0.5, -4, 1, 7), Color(0.16, 0.11, 0.09)) # Window bar
