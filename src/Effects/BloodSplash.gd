extends CPUParticles2D

func _ready():
	emitting = true
	# Auto-free after particles fade
	get_tree().create_timer(lifetime + 0.5).timeout.connect(queue_free)
