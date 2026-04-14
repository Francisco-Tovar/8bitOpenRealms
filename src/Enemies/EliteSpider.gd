extends "res://src/Enemies/EnemyBase.gd"

var burst_timer = 0.0
var burst_count = 0

func _ready():
	super._ready()
	add_to_group("elites")
	speed = 35.0 # Agile spider
	hp = 300.0 # Adjusted
	fire_rate = 1.2 # Burst logic handled in _process or timer
	fire_timer = 1.0 # Wait 1s before first attack burst
	can_despawn = false
	
	if has_node("HPBar"):
		$HPBar.max_value = hp
		$HPBar.value = hp
		$HPBar.show()
	
	# Visual scale
	scale = Vector2(1.75, 1.75)

	modulate = Color(1, 1, 1, 1) # SOLID - No more ghost effect
	
func take_damage(amount: float):
	super.take_damage(amount)
	if has_node("HPBar"):
		$HPBar.show() # FORCE Elite HP bar visibility

func _fire_pattern():
	if not player_ref: return
	
	var dist = global_position.distance_to(player_ref.global_position)
	if dist > 350.0: return 
	
	# Venom Burst: 5 fast bullets in a spread towards player
	if BulletManager:
		AudioManager.play_enemy_shoot()
		var base_dir = (player_ref.global_position - global_position).normalized()
		
		for i in range(5):
			var spread = deg_to_rad((i - 2) * 15.0) # -30, -15, 0, 15, 30
			var dir = base_dir.rotated(spread)
			# Spawn green bullets
			BulletManager.spawn_bullet(global_position, dir, 180.0, false, 4.0)

func _die():
	print("EliteSpider: EXTERMINATED!")
	# Drop lots of gold
	# Find our parent chunk to get safe floor positions
	var parent_chunk = null
	for node in get_tree().get_nodes_in_group("chunks"):
		var rect = Rect2(node.global_position, Vector2(256, 256))
		if rect.has_point(global_position):
			parent_chunk = node
			break

	for i in range(randi_range(2, 3)):
		var coin = gold_coin_scene.instantiate()
		var spawn_pos = global_position + Vector2(randf_range(-40, 40), randf_range(-40, 40))
		
		if parent_chunk and parent_chunk.has_method("find_closest_floor_pos"):
			spawn_pos = parent_chunk.find_closest_floor_pos(spawn_pos)
			
		coin.global_position = spawn_pos
		get_parent().add_child(coin)
		
	# Drop recovery potions (0-1)
	for i in range(randi_range(0, 1)):
		var pot_scene = potion_small if randf() < 0.6 else potion_large
		var pot = pot_scene.instantiate()
		var spawn_pos = global_position + Vector2(randf_range(-30, 30), randf_range(-30, 30))
		if parent_chunk and parent_chunk.has_method("find_closest_floor_pos"):
			spawn_pos = parent_chunk.find_closest_floor_pos(spawn_pos)
		pot.global_position = spawn_pos
		get_parent().add_child(pot)
	
	# Signal Victory (Counters reset in WorldManager via mark_elite_as_defeated)
	queue_free()
