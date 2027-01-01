extends EnemyBase

var spiral_offset = 0.0
var _volleys := 0
var elite_color: Color = Color(0, 0.4, 1.0) # Deep Blue
var simple_sword_scene = preload("res://src/Items/weapons/SimpleSword.tscn")

func _ready():
	add_to_group("elites")
	speed = 25.0 # Elites are heavy/slow
	hp = 900.0
	max_hp = 900.0
	fire_rate = 1.6 # Reduced frequency (30% of original 0.5s)
	can_despawn = true
	exp_reward = 75.0
	first_kill = "elite_crab"
	
	# Visual scale
	scale = Vector2(1.0, 1.0)
	separation_radius = 40.0
	separation_weight = 3.0
	# Apply Elite Outline
	set_outline(elite_color)
	super._ready() # Scale HP/EXP here
	
	if has_node("HPBar"):
		$HPBar.max_value = hp
		$HPBar.value = hp
		$HPBar.show()

func _physics_process(delta: float):
	super._physics_process(delta)
	_update_directional_animation()

func _update_directional_animation():
	if velocity.length() < 5.0 or _stagger_timer > 0.0: 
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
	
	var dist = global_position.distance_to(target().global_position)
	if dist > 400.0: return 
	
	_volleys += 1
	if _volleys % 3 == 2 and dist < 95.0:
		_slam()
		return
	spiral_offset += 0.2
	
	# Spiral Pattern: 8 bullets spinning
	if BulletManager:
		AudioManager.play_at("elite_shoot", global_position)
		for i in range(8):
			var angle = (i * PI / 4.0) + spiral_offset
			var dir = Vector2.RIGHT.rotated(angle)
			BulletManager.spawn_bullet(global_position, dir, 120.0, false, 5.0, 22.0 * damage_multiplier)

## Both claws on the ground; then the shock runs outward. First away from him, then back in.
func _slam() -> void:
	var near := Telegraph.circle(58.0)
	near.time = 0.85
	near.damage = 72.0
	near.shake = 4.0
	near.struck.connect(func() -> void:
		if is_dead: return
		var wave := Telegraph.ring(54.0, 104.0)
		wave.time = 0.65
		wave.damage = 50.0
		wave.shake = 2.0
		cast(wave))
	cast(near)

func _die():
	print("EliteCrab: DEFEATED!")
	AudioManager.play_at("die_big", global_position)
	drop_loot()
	
	# Signal Victory (Counters reset in WorldManager via mark_elite_as_defeated)
	_grant_exp_to_player()
	
	# Elite Death Explosion
	_spawn_death_particles()
	
	queue_free()

# Override for more gore than normal enemies
func _spawn_death_particles():
	var parent = get_parent()
	if not parent: return
	
	var chunks = CPUParticles2D.new()
	chunks.emitting = false
	chunks.one_shot = true
	chunks.amount = 25 # More than normal enemies (12)
	chunks.lifetime = 0.8
	chunks.explosiveness = 1.0
	chunks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	chunks.emission_sphere_radius = 12.0
	chunks.spread = 180.0
	chunks.gravity = Vector2(0, 450)
	chunks.initial_velocity_min = 100.0
	chunks.initial_velocity_max = 200.0
	chunks.scale_amount_min = 3.0
	chunks.scale_amount_max = 6.0
	chunks.color = Color("#a10000")
	
	parent.add_child(chunks)
	chunks.global_position = global_position
	chunks.emitting = true
	get_tree().create_timer(1.2).timeout.connect(chunks.queue_free)
	
	# Elite Screenshake
	if is_instance_valid(player_ref) and player_ref.has_method("apply_screenshake"):
		player_ref.apply_screenshake(4.0, 0.15)
