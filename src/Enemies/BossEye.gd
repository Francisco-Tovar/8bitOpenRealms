extends "res://src/Enemies/EnemyBase.gd"

var spiral_offset = 0.0

func _ready():
	super._ready()
	add_to_group("bosses")
	speed = 20.0 # Bosses are heavy/slow
	hp = 500.0
	fire_rate = 0.5 # Fires faster patterns
	can_despawn = false
	
	if has_node("HPBar"):
		$HPBar.max_value = hp
		$HPBar.value = hp
		$HPBar.show()
	
	# Visual scale
	scale = Vector2(3.0, 3.0)
	modulate = Color(1.5, 0.5, 0.5, 1.0) # Evil red glow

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
	print("BossEye: DEFEATED!")
	# Drop lots of gold
	for i in range(10):
		var coin = gold_coin_scene.instantiate()
		coin.global_position = global_position + Vector2(randf_range(-20, 20), randf_range(-20, 20))
		get_parent().add_child(coin)
	
	# Drop recovery potions (3-4)
	for i in range(randi_range(3, 4)):
		var pot_scene = potion_small if randf() < 0.7 else potion_large
		var pot = pot_scene.instantiate()
		pot.global_position = global_position + Vector2(randf_range(-25, 25), randf_range(-25, 25))
		get_parent().add_child(pot)
	
	# Signal Victory
	if StatBus:
		StatBus.artifact_equipped.emit(true) # Bonus relic unlock on boss kill
	
	queue_free()
