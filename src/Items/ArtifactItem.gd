extends Area2D

func _ready():
	body_entered.connect(_on_body_entered)
	# High-stakes artifact glow
	var tween = create_tween().set_loops()
	tween.tween_property(self, "modulate", Color(1, 0.5, 0, 1), 0.3)
	tween.tween_property(self, "modulate", Color(0, 1, 1, 1), 0.3)
	
	print("ArtifactItem: Ready to be collected.")

func _on_body_entered(body):
	if body.is_in_group("player"):
		print("ArtifactItem: Pulse established. Activating Chassis switch.")
		if AudioManager:
			AudioManager.play("loot_rare")
		if StatBus:
			StatBus.artifact_equipped.emit(true)
		queue_free()
