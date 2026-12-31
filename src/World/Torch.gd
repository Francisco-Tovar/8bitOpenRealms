extends Node2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var light: PointLight2D = $PointLight2D

func _ready():
	# Deterministic start frame from position so chunk loading never advances global RNG
	sprite.frame = abs(hash(Vector2i(int(position.x), int(position.y)))) % 3
	sprite.play("burn")
	
	# Initial light intensity
	if light:
		_flicker()

func _flicker():
	var tween = create_tween().set_loops()
	tween.tween_property(light, "energy", 0.9, 0.8).set_trans(Tween.TRANS_SINE)
	tween.tween_property(light, "energy", 1.1, 0.8).set_trans(Tween.TRANS_SINE)
	
	# Randomly vary the scale too
	var scale_tween = create_tween().set_loops()
	scale_tween.tween_property(light, "texture_scale", 2.4, 1.0).set_trans(Tween.TRANS_SINE)
	scale_tween.tween_property(light, "texture_scale", 2.6, 1.0).set_trans(Tween.TRANS_SINE)
