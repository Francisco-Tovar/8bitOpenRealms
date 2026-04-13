extends Area2D

func _ready():
	add_to_group("gold")
	
	# Simple animation: rotate and hover
	var tween = create_tween().set_loops()
	tween.tween_property($Sprite2D, "rotation_degrees", 360.0, 2.0).from(0.0)
	
	var hover_tween = create_tween().set_loops()
	hover_tween.tween_property($Sprite2D, "position:y", -2.0, 0.4).set_trans(Tween.TRANS_SINE)
	hover_tween.tween_property($Sprite2D, "position:y", 2.0, 0.4).set_trans(Tween.TRANS_SINE)
	
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if body.is_in_group("player"):
		if body.has_method("collect_gold"):
			body.collect_gold(1)
		queue_free()
