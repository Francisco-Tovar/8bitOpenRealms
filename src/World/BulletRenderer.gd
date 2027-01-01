extends Node2D
## Shows the shots that BulletManager keeps. It has to stand in the world itself, which is drawn in a
## viewport of its own, out of reach of the autoload.

func _enter_tree() -> void:
	BulletManager.renderer = self

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	BulletManager.draw_shots(self)
