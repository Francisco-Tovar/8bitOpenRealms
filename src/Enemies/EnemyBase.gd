extends CharacterBody2D

var speed = 40.0
var hp = 100.0
var stopping_dist = 32.0
var entity_id: String = "" # Used for state persistence

signal died(id)

var fire_timer = 0.0
var fire_rate = 2.0 
var can_despawn = true # Elites will set this to false

var player_ref: Node2D = null
var potion_small = preload("res://src/Items/HealthPotion_Small.tscn")
var potion_large = preload("res://src/Items/HealthPotion_Large.tscn")
var gold_coin_scene = preload("res://src/Items/GoldCoin.tscn")

func _ready():
	add_to_group("enemies")
	if is_inside_tree():
		var tree = get_tree()
		if tree:
			var players = tree.get_nodes_in_group("player")
			if players.size() > 0:
				player_ref = players[0]
	
	if has_node("HPBar"):
		$HPBar.hide()

func _physics_process(delta: float):
	if player_ref:
		var to_player = player_ref.global_position - global_position
		var dist = to_player.length()
		
		# 1. Behavior: Stop if too close to avoid jitter vs player
		if dist > stopping_dist and dist < 300.0:
			var target_dir = to_player.normalized()
			
			# 2. Separation: Avoid clumping with other enemies
			var separation = _get_separation_vector()
			var move_dir = (target_dir + separation * 1.5).normalized()
			
			velocity = velocity.lerp(move_dir * speed, delta * 4.0)
		else:
			# Brake smoothly
			velocity = velocity.lerp(Vector2.ZERO, delta * 6.0)
		
		move_and_slide()
		
		# Cleanup if way too far (Out of active 3x3 + buffer = ~800 pixels)
		if can_despawn and dist > 800.0:
			queue_free()
			
	# Fire pattern Logic
	fire_timer -= delta
	if fire_timer <= 0:
		fire_timer = fire_rate
		_fire_pattern()

func _get_separation_vector() -> Vector2:
	var separation = Vector2.ZERO
	var neighbors = get_tree().get_nodes_in_group("enemies")
	for enemy in neighbors:
		if enemy == self: continue
		var dist = global_position.distance_to(enemy.global_position)
		if dist < 24.0: # Separation radius
			var offset = global_position - enemy.global_position
			separation += offset.normalized() * (24.0 / max(0.1, dist))
	return separation

func _fire_pattern():
	if not player_ref: return
	
	var dist = global_position.distance_to(player_ref.global_position)
	if dist > 150.0: return 
	
	var dir = (player_ref.global_position - global_position).normalized()
	if BulletManager:
		AudioManager.play_enemy_shoot()
		var dmg = 25.0 + randf_range(-2, 2)
		BulletManager.spawn_bullet(global_position, dir, 100.0, false, 3.0, dmg)

func take_damage(amount: float):
	hp -= amount
	if has_node("HPBar"):
		$HPBar.value = hp
		if hp < 100.0:
			$HPBar.show()
	if hp <= 0:
		died.emit(entity_id)
		_die()
		
func knockback(dir: Vector2, force: float):
	velocity = dir.normalized() * force
	# Jitter a bit to show impact
	global_position += dir.normalized() * 2.0
		
func _die():
	# Loot spawn logic: Safe positioning is now handled by the items internally via physics
	# Health Potion Drop
	if randf() < 0.15:
		var pot_scene = potion_small if randf() < 0.75 else potion_large
		var pot = pot_scene.instantiate()
		pot.global_position = global_position
		get_parent().add_child(pot)
	
	# Gold Coin Drop
	if randf() < 0.40:
		var coin = gold_coin_scene.instantiate()
		coin.global_position = global_position
		get_parent().add_child(coin)
		
	queue_free()
