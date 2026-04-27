extends "res://src/Enemies/EnemyBase.gd"

var spiral_offset = 0.0

func _ready():
	super._ready()
	add_to_group("elites")
	speed = 25.0 # Elites are heavy/slow
	hp = 250.0
	fire_rate = 1.6 # Reduced frequency (30% of original 0.5s)
	can_despawn = true
	
	if has_node("HPBar"):
		$HPBar.max_value = hp
		$HPBar.value = hp
		$HPBar.show()
	
	# Visual scale
	scale = Vector2(0.8, 0.8)
	#modulate = Color(1, 1, 1, 1) # Standard colors

func _physics_process(delta: float):
	super._physics_process(delta)
	_update_directional_animation()

func _update_directional_animation():
	if velocity.length() < 5.0: 
		if has_node("AnimatedSprite2D"):
			$AnimatedSprite2D.stop()
		return
	
	var anim = "walk_down"
	if abs(velocity.x) > abs(velocity.y):
		anim = "walk_right" if velocity.x > 0 else "walk_left"
	else:
		anim = "walk_down" if velocity.y > 0 else "walk_up"
		
	if has_node("AnimatedSprite2D") and $AnimatedSprite2D.animation != anim:
		$AnimatedSprite2D.play(anim)

func _fire_pattern():

	if not player_ref: return
	
	var dist = global_position.distance_to(player_ref.global_position)
	if dist > 400.0: return 
	
	spiral_offset += 0.2
	
	# Spiral Pattern: 8 bullets spinning
	if BulletManager:
		AudioManager.play_enemy_shoot()
		for i in range(8):
			var angle = (i * PI / 4.0) + spiral_offset
			var dir = Vector2.RIGHT.rotated(angle)
			BulletManager.spawn_bullet(global_position, dir, 120.0, false, 5.0)

func _die():
	print("EliteCrab: DEFEATED!")
	for i in range(randi_range(2, 3)):
		var coin = gold_coin_scene.instantiate()
		coin.global_position = global_position + Vector2(randf_range(-20, 20), randf_range(-20, 20))
		get_parent().add_child(coin)
	
	# Drop recovery potions (0-1)
	for i in range(randi_range(0, 1)):
		var pot_scene = potion_small if randf() < 0.7 else potion_large
		var pot = pot_scene.instantiate()
		pot.global_position = global_position + Vector2(randf_range(-25, 25), randf_range(-25, 25))
		get_parent().add_child(pot)
	
	# Signal Victory (Counters reset in WorldManager via mark_elite_as_defeated)
	queue_free()
