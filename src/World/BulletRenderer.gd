extends Node2D

func _process(_delta):
	# Forces redraw every frame to show bullets stored in the Autoload
	queue_redraw()

func _draw():
	if not BulletManager or BulletManager.bullets.is_empty():
		return
		
	for b in BulletManager.bullets:
		var tex = BulletManager.knife_texture if b.is_player_bullet else BulletManager.ball_texture
		var angle = 0.0
		if b.is_player_bullet:
			angle = b.velocity.angle() + PI/2.0
			
		var xform = Transform2D(angle, b.pos)
		draw_set_transform_matrix(xform)
		draw_texture_rect(tex, Rect2(-8, -8, 16, 16), false)
	
	# Reset
	draw_set_transform_matrix(Transform2D())
