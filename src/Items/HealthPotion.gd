extends Area2D
class_name HealthPotion

@export var heal_amount: float = 10.0

func _ready():
	add_to_group("potions")
	# Simple animation: hover up and down
	var tween = create_tween().set_loops()
	tween.tween_property($Sprite2D, "position:y", -2.0, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_property($Sprite2D, "position:y", 2.0, 0.5).set_trans(Tween.TRANS_SINE)
	
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if body.is_in_group("player"):
		if body.has_method("heal"):
			body.heal(heal_amount)
		AudioManager.play_tactile_clack()
		queue_free()
