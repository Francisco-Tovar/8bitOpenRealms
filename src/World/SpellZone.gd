extends Node2D
class_name SpellZone
## Ground that does something for a while: a war banner, raining thorns, a cloud of plague.

const TICK := 0.3
const COLORS := {"banner": Color(1.0, 0.78, 0.30), "thorns": Color(0.55, 0.85, 0.35), "plague": Color(0.45, 0.85, 0.25)}

var look: String
var radius: float
var life: float
var on_tick: Callable # Called every TICK with this zone
var _age := 0.0
var _next := 0.0
var _bits: Array[Vector3] = [] # Place in the circle, and when in its cycle

static func spawn(where: Node, at: Vector2, what: String, size: float, seconds: float, each_tick: Callable) -> SpellZone:
	var zone := SpellZone.new()
	zone.look = what
	zone.radius = size
	zone.life = seconds
	zone.on_tick = each_tick
	zone.position = at
	if what != "banner": # That one stands, and is sorted with the things around it
		zone.z_index = 3
	for i in int(size * 0.42):
		var spot := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * size * 0.92
		zone._bits.append(Vector3(spot.x, spot.y * 0.8, randf()))
	where.add_child(zone)
	return zone

func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	if _age >= _next:
		_next += TICK
		if on_tick.is_valid():
			on_tick.call(self)
	queue_redraw()

func _draw() -> void:
	var color: Color = COLORS[look]
	var fade := minf(1.0, minf(_age * 5.0, (life - _age) * 2.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.8))
	draw_circle(Vector2.ZERO, radius, Color(color, 0.10 * fade))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(color, 0.45 * fade), 1.5)
	draw_set_transform(Vector2.ZERO)
	match look:
		"thorns":
			for bit in _bits: # Each falls, and sticks for a moment
				var fall := fmod(_age * 1.8 + bit.z, 1.0)
				var at := Vector2(bit.x, bit.y - maxf(0.0, 0.5 - fall) * 90.0).round()
				draw_line(at + Vector2(-2, -8), at, Color(0.36, 0.25, 0.14, fade), 2.0)
				draw_line(at + Vector2(-1, -3), at, Color(color, fade), 2.0)
		"plague":
			for bit in _bits:
				var swell := sin((_age * 0.7 + bit.z) * TAU)
				draw_circle(Vector2(bit.x + swell * 4.0, bit.y - 2.0).round(), 6.0 + 2.5 * swell, Color(color.darkened(0.25 * bit.z), 0.17 * fade))
				var rise := fmod(_age * 0.8 + bit.z, 1.0)
				draw_rect(Rect2(Vector2(bit.x, bit.y - rise * 16.0).round(), Vector2(2, 2)), Color(0.75, 1.0, 0.4, (1.0 - rise) * fade))
		"banner":
			var wood := Color(0.30, 0.20, 0.13)
			draw_rect(Rect2(-6, -1, 12, 3), Color(0, 0, 0, 0.35))
			draw_rect(Rect2(-1, -34, 3, 35), Color(0.08, 0.06, 0.07))
			draw_rect(Rect2(0, -34, 1, 34), wood)
			draw_rect(Rect2(-1, -37, 3, 3), color)
			for x in 17: # The cloth, one column at a time, waving
				var wave := roundf(sin(_age * 6.0 - x * 0.5) * minf(1.6, x * 0.2))
				var drop := 15.0 - absf(8.0 - x) * -0.5 - (4.0 if x > 12 else 0.0)
				draw_rect(Rect2(2 + x, -33 + wave, 1, drop + 1), Color(0.08, 0.06, 0.07))
				draw_rect(Rect2(2 + x, -32 + wave, 1, drop - 1), Color(0.62, 0.13, 0.13).darkened(0.25 if wave < 0.0 else 0.0))
				if x > 5 and x < 12:
					draw_rect(Rect2(2 + x, -27 + wave, 1, 4), color)
