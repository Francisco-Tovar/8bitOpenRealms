extends EnemyBase

var is_attacking = false
var attack_cooldown = 1.0
var attack_timer = 0.0

func _ready():
	speed = 48.0 # 20% faster than base/original speed (40.0 * 1.2)
	hp = 50.0
	max_hp = 50.0
	fire_rate = 1.5 # Shoot or melee every 1.5 seconds
	stopping_dist = 64.0 # Shoot from distance, melee if player gets too close
	exp_reward = 10.0
	
	super._ready()
	
func _physics_process(delta: float):
	super._physics_process(delta)
	_update_directional_animation()
	
	if attack_timer > 0:
		attack_timer -= delta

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
	if dist < 28.0: # Melee range
		if attack_timer <= 0:
			_perform_melee_attack()
	elif dist <= 175.0: # On-screen ranged shooting range (no off-screen sniping)
		_shoot_bullet()

func _shoot_bullet():
	var dir = (player_ref.global_position - global_position).normalized()
	if BulletManager:
		AudioManager.play_enemy_shoot()
		# Basic ranged damage scaled with enemy level multiplier
		var dmg = (12.0 + randf_range(-2, 2)) * damage_multiplier
		BulletManager.spawn_bullet(global_position, dir, 120.0, false, 3.0, dmg)

func _perform_melee_attack():
	attack_timer = attack_cooldown
	
	# Face player for attack
	var dir = (player_ref.global_position - global_position).normalized()
	if has_node("AttackPivot"):
		$AttackPivot.rotation = dir.angle()
	
	# Visual feedback for attack
	var original_modulate = modulate
	var tween = create_tween().set_parallel(true)
	
	# Body flash
	tween.tween_property(self, "modulate", Color(2, 2, 2, 1), 0.1)
	tween.chain().tween_property(self, "modulate", original_modulate, 0.2)
	
	# Slash VFX
	if has_node("AttackPivot/SlashVFX"):
		var slash = $AttackPivot/SlashVFX
		slash.visible = true
		slash.modulate.a = 1.0
		slash.scale = Vector2(0.5, 0.5)
		
		# Animate Slash
		tween.tween_property(slash, "scale", Vector2(1.5, 1.5), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(slash, "modulate:a", 0.0, 0.2).set_delay(0.1)
	
	# Dash towards player
	velocity = dir * 200.0
	
	# Deal damage if player is still close
	if player_ref.has_method("take_damage"):
		var dmg = randf_range(15, 20) * damage_multiplier
		player_ref.take_damage(dmg, global_position)
		
		# Oomph: Apply screenshake via player
		if player_ref.has_method("apply_screenshake"):
			player_ref.apply_screenshake(5.0, 0.15)
		
	if AudioManager:
		# Use a generic hit sound if available
		pass 
