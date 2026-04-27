extends Area2D

func _ready():
	scale = Vector2(2.0, 2.0)
	add_to_group("portals")
	body_entered.connect(_on_body_entered)
	# Check for people already standing inside on spawn
	call_deferred("_check_initial_overlap")
	print("ExtractionPortal: Ready.")

func _check_initial_overlap():
	for body in get_overlapping_bodies():
		_on_body_entered(body)

func _on_body_entered(body):
	if body.is_in_group("player"):
		print("ExtractionPortal: Player reached extraction point!")
		if StatBus:
			StatBus.session_win.emit()
		queue_free()
