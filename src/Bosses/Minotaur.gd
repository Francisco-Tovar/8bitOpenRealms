extends EnemyBase

var spiral_offset = 0.0
var boss_color: Color = Color(1.0, 0.1, 0.1) # Aggressive Red

func _ready():
	add_to_group("bosses")
	speed = 26.0        # was 30.6 (-15%)
	hp = 867.0          # was 1020 (-15%)
	max_hp = 867.0
	fire_rate = 0.694   # was 0.816 (-15%)
	can_despawn = false
	exp_reward = 1000.0
	
	scale = Vector2(1.5, 1.5) # Bosses are huge
	separation_radius = 64.0
	separation_weight = 5.0
	
	# Apply Boss Outline
	set_outline(boss_color, 2.0)
	super._ready()
	
	if has_node("HPBar"):
		$HPBar.max_value = hp
		$HPBar.value = hp
		$HPBar.show()
		# Make HP bar wider for boss
		$HPBar.custom_minimum_size = Vector2(40, 4)
		$HPBar.position.x = -20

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
	if dist > 500.0: return 
	
	if BulletManager:
		AudioManager.play_enemy_shoot()
		
		# Phase logic based on HP
		var hp_percent = hp / max_hp
		
		if hp_percent > 0.5:
			# Phase 1: Expanding Nova + Targeted Burst
			_pattern_nova(8, 120.0)
			_pattern_targeted(3, 0.15)
		else:
			# Phase 2: Rapid Spiral + Heavy Targeted
			_pattern_nova(12, 160.0, true)
			_pattern_targeted(5, 0.1)
			speed = 34.7 # Enrage speed (was 40.8, -15%)

func _pattern_nova(count: int, b_speed: float, should_rotate: bool = false):
	if should_rotate: spiral_offset += 0.2
	for i in range(count):
		var angle = (i * TAU / count) + spiral_offset
		var dir = Vector2.RIGHT.rotated(angle)
		BulletManager.spawn_bullet(global_position, dir, b_speed, false, 4.0, 8.67 * damage_multiplier)

func _pattern_targeted(count: int, spread: float):
	var to_player = (player_ref.global_position - global_position).normalized()
	var start_angle = -((count - 1) * spread) / 2.0
	for i in range(count):
		var dir = to_player.rotated(start_angle + i * spread)
		BulletManager.spawn_bullet(global_position, dir, 180.0, false, 3.0, 11.56 * damage_multiplier)

func _die():
	print("BOSS DEFEATED: Minotaur has fallen!")
	
	# Massive Loot Explosion
	for i in range(15):
		var coin = gold_coin_scene.instantiate()
		coin.global_position = global_position + Vector2(randf_range(-50, 50), randf_range(-50, 50))
		get_parent().add_child(coin)
	
	for i in range(3):
		var pot = potion_large.instantiate()
		pot.global_position = global_position + Vector2(randf_range(-40, 40), randf_range(-40, 40))
		get_parent().add_child(pot)
	
	_grant_exp_to_player()
	
	# Signal WorldManager about boss defeat if needed
	if WorldManager and WorldManager.has_method("mark_boss_as_defeated"):
		WorldManager.mark_boss_as_defeated()
	
	# Visual feedback for boss death
	if StatBus:
		StatBus.spawn_text.emit(global_position, "BOSS SLAIN!", Color.GOLD, true)
		
	# Massive Gory Explosion
	_spawn_death_particles()
	
	queue_free()

# Override for a bigger explosion
func _spawn_death_particles():
	var parent = get_parent()
	if not parent: return
	
	var chunks = CPUParticles2D.new()
	chunks.emitting = false
	chunks.one_shot = true
	chunks.amount = 40 # Much more gore for a boss
	chunks.lifetime = 1.0
	chunks.explosiveness = 1.0
	chunks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	chunks.emission_sphere_radius = 20.0
	chunks.spread = 180.0
	chunks.gravity = Vector2(0, 500)
	chunks.initial_velocity_min = 120.0
	chunks.initial_velocity_max = 250.0
	chunks.scale_amount_min = 4.0
	chunks.scale_amount_max = 8.0
	chunks.color = Color("#7a0000") # Darker, more visceral red
	
	parent.add_child(chunks)
	chunks.global_position = global_position
	chunks.emitting = true
	
	# Cleanup
	get_tree().create_timer(1.5).timeout.connect(chunks.queue_free)
	
	# BOSS Screenshake (Massive)
	if player_ref and player_ref.has_method("apply_screenshake"):
		player_ref.apply_screenshake(8.0, 0.4)
