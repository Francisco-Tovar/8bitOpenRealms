extends Node2D

@onready var light: PointLight2D = $PointLight2D

func _ready():
	if light:
		_start_flicker()

func _start_flicker():
	# Intense flickering for a fireplace
	var energy_tween = create_tween().set_loops()
	energy_tween.tween_property(light, "energy", 1.8, 0.4).set_trans(Tween.TRANS_SINE)
	energy_tween.tween_property(light, "energy", 2.4, 0.4).set_trans(Tween.TRANS_SINE)
	
	var scale_tween = create_tween().set_loops()
	scale_tween.tween_property(light, "texture_scale", 9.5, 0.6).set_trans(Tween.TRANS_SINE)
	scale_tween.tween_property(light, "texture_scale", 10.5, 0.6).set_trans(Tween.TRANS_SINE)
