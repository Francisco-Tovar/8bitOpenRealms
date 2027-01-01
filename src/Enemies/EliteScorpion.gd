extends EnemyBase

var burst_timer = 0.0
var _volleys := 0
var burst_count = 0
var elite_color: Color = Color(0, 0.4, 1.0) # Deep Blue
var simple_sword_scene = preload("res://src/Items/weapons/SimpleSword.tscn")

func _ready():
	add_to_group("elites")
	speed = 30.0 # Agile scorpion
	hp = 850.0
	max_hp = 850.0
	fire_rate = 1.0 # Burst logic handled in _process or timer
	fire_timer = 1.0 # Wait 1s before first attack burst
	can_despawn = true
	exp_reward = 80.0
	first_kill = "elite_scorpion"
	
	# Visual scale - adjusted for the new high-res sprite (was too small at 0.7)
	scale = Vector2(1.0, 1.0)
	separation_radius = 45.0
	separation_weight = 3.5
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
	if velocity.length() < 5.0 or _stagger_timer > 0.0: return # Small threshold
	
	var anim = "walk_down"
	if abs(velocity.x) > abs(velocity.y):
		# Horizontal movement
		anim = "walk_right" if velocity.x > 0 else "walk_left"
	else:
		# Vertical movement
		anim = "walk_down" if velocity.y > 0 else "walk_up"
		
	if has_node("AnimatedSprite2D") and $AnimatedSprite2D.animation != anim:
		$AnimatedSprite2D.play(anim)
	
func take_damage(amount: float):
	super.take_damage(amount)
	if has_node("HPBar"):
		$HPBar.show() # FORCE Elite HP bar visibility

func _fire_pattern():
	if not is_instance_valid(player_ref): return
	
	var dist = global_position.distance_to(target().global_position)
	if dist > 350.0: return 
	
	_volleys += 1
	if _volleys % 3 == 2 and dist < 150.0: # The sting: straight ahead, and far
		var sting := Telegraph.lane(target().global_position - global_position, 165.0, 24.0)
		sting.time = 0.7
		sting.damage = 70.0
		sting.sound = "claw"
		sting.shake = 4.0
		cast(sting)
		return

	# Venom Burst: 5 fast bullets in a spread towards player
	if BulletManager:
		AudioManager.play_at("elite_shoot", global_position)
		var base_dir = (target().global_position - global_position).normalized()
		
		for i in range(5):
			var spread = deg_to_rad((i - 2) * 15.0) # -30, -15, 0, 15, 30
			var dir = base_dir.rotated(spread)
			# Spawn green bullets
			BulletManager.spawn_bullet(global_position, dir, 180.0, false, 4.0, 26.0 * damage_multiplier)

func _die():
	print("EliteScorpion: EXTERMINATED!")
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
