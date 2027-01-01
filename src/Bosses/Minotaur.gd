extends EnemyBase

var spiral_offset = 0.0
var boss_color: Color = Color(1.0, 0.1, 0.1) # Aggressive Red

func _ready():
	add_to_group("bosses")
	speed = 26.0        # was 30.6 (-15%)
	hp = 3400.0
	max_hp = 3400.0
	fire_rate = 0.694   # was 0.816 (-15%)
	can_despawn = false
	exp_reward = 200.0 # One to two levels
	first_kill = "minotaur"
	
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

const RUSH_SPEED := 560.0

var _shots := 0
var _rush := 0.0 # Seconds left of a charge
var _rush_dir := Vector2.ZERO

func _physics_process(delta: float):
	if _rush > 0.0 and not is_dead:
		_rush -= delta
		_suffer(delta)
		velocity = _rush_dir * RUSH_SPEED if _rush > 0.0 else Vector2.ZERO
		move_and_slide()
		if _rush <= 0.0:
			collision_mask = 7
		return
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
	if not is_instance_valid(player_ref): return
	
	var dist = global_position.distance_to(player_ref.global_position)
	if dist > 500.0: return 
	_shots += 1
	if _shots % (4 if hp < max_hp * 0.5 else 5) == 0:
		_heavy_blow(dist)
		return
	
	if BulletManager:
		AudioManager.play_at("elite_shoot", global_position)
		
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

## Every few volleys he goes for him himself.
func _heavy_blow(dist: float) -> void:
	var way := (player_ref.global_position - global_position).normalized()
	var raging: bool = hp < max_hp * 0.5
	if dist < 85.0:
		if raging and randf() < 0.5: # Stamps: away from him, then back in
			var stamp := Telegraph.circle(66.0)
			stamp.time = 0.9
			stamp.damage = 62.0
			stamp.shake = 6.0
			stamp.struck.connect(func() -> void:
				if is_dead: return
				var wave := Telegraph.ring(60.0, 126.0)
				wave.time = 0.7
				wave.damage = 46.0
				wave.shake = 3.0
				cast(wave))
			cast(stamp)
		else: # A wide swing of the axe
			var swing := Telegraph.cone(way, 98.0, 130.0)
			swing.time = 0.8
			swing.damage = 66.0
			swing.sound = "swing_heavy"
			swing.shake = 5.0
			cast(swing)
	elif raging and randf() < 0.5: # The ceiling comes down around him
		for i in 4:
			var at := player_ref.global_position
			if i > 0:
				var off := Vector2.from_angle(way.angle() + i * TAU / 3.0) * 52.0
				var ray := PhysicsRayQueryParameters2D.create(at, at + off, 1)
				if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
					continue # There is a wall
				at += off
			var rock := Telegraph.circle(30.0)
			rock.time = 0.85 + 0.12 * i
			rock.damage = 52.0
			rock.shake = 2.0
			if i == 0:
				cast(rock, at)
			else:
				lay(rock, at)
	else: # Charges
		var run := Telegraph.lane(way, _room(way, minf(dist + 70.0, 230.0)), 46.0)
		run.time = 0.85
		run.damage = 72.0
		run.shake = 6.0
		run.struck.connect(func() -> void:
			if is_dead: return
			_rush = maxf(0.0, run.reach - 24.0) / RUSH_SPEED
			_rush_dir = way
			collision_mask = 1) # Past everybody, up to the wall
		cast(run)

func _pattern_nova(count: int, b_speed: float, should_rotate: bool = false):
	if should_rotate: spiral_offset += 0.2
	for i in range(count):
		var angle = (i * TAU / count) + spiral_offset
		var dir = Vector2.RIGHT.rotated(angle)
		BulletManager.spawn_bullet(global_position, dir, b_speed, false, 4.0, 16.0 * damage_multiplier)

func _pattern_targeted(count: int, spread: float):
	var to_player = (player_ref.global_position - global_position).normalized()
	var start_angle = -((count - 1) * spread) / 2.0
	for i in range(count):
		var dir = to_player.rotated(start_angle + i * spread)
		BulletManager.spawn_bullet(global_position, dir, 180.0, false, 3.0, 22.0 * damage_multiplier)

func _die():
	print("BOSS DEFEATED: Minotaur has fallen!")
	
	AudioManager.play("die_big")
	drop_loot()
	
	_grant_exp_to_player()
	
	# Boss defeat notification to WorldManager is handled exclusively via the `died` signal
	# connected in WorldChunk._on_boss_died (or fallback if spawned outside an arena via debug)
	if not died.has_connections() and WorldManager and WorldManager.has_method("mark_boss_as_defeated"):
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
	if is_instance_valid(player_ref) and player_ref.has_method("apply_screenshake"):
		player_ref.apply_screenshake(8.0, 0.4)
