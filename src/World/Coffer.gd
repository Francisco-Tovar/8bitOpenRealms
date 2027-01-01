extends CampSpot
class_name Coffer
## The big chest at the camp (see Stash). The lid swings open while he looks inside.

const FRAMES := 14

var _light: Sprite2D
var _tween: Tween
var _lid := 0.0:
	set(value):
		_lid = value
		body.frame = clampi(roundi(value * (FRAMES - 1)), 0, FRAMES - 1)
		if _light:
			_light.modulate.a = clampf(value, 0.0, 1.0) * 0.38
			_light.scale = Vector2.ONE * (0.6 + 0.5 * value)

func _init() -> void:
	setup(load("res://src/Assets/World/npc/coffer.png"), "Coffer", "open", Vector2(54, 20), FRAMES)
	reach = 60.0
	top = 44.0
	shadow = Vector2(0, 32)
	# Gold light out of the chest
	_light = make_glow(Color(1.0, 0.75, 0.32, 0.8), 110)
	_light.position = Vector2(0, -22)
	_light.modulate.a = 0.0
	add_child(_light)

func set_open(open: bool) -> void:
	if _tween:
		_tween.kill()
	AudioManager.play("coffer_open" if open else "coffer_close")
	_tween = create_tween()
	if open:
		# A heave, the lid swings up and past the top, and settles
		_tween.tween_property(body, "scale", Vector2(1.03, 0.95), 0.08)
		_tween.tween_property(self, "_lid", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_property(body, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_tween.tween_property(self, "_lid", 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_tween.tween_property(body, "scale", Vector2(1.03, 0.95), 0.05)
		_tween.tween_property(body, "scale", Vector2.ONE, 0.12)
