extends CharacterBody2D
class_name EnemyBase

var speed = 40.0
var hp = 100.0
var max_hp = 100.0
var stopping_dist = 32.0
var exp_reward: float = 15.0
var entity_id: String = "" # Used for state persistence

# Progression Stats
var level: int = 1
var damage_multiplier: float = 1.0
# Anti-Stacking Stats
var separation_radius: float = 28.0
var separation_weight: float = 2.5

func set_outline(color: Color, width: float = 1.0):
	if has_node("AnimatedSprite2D"):
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://src/Shaders/Outline.gdshader")
		mat.set_shader_parameter("outline_color", color)
		mat.set_shader_parameter("width", width)
		$AnimatedSprite2D.material = mat

signal died(id)

var fire_timer = 0.0
var fire_rate = 2.0 
var can_despawn = true # Elites will set this to false
var is_dead: bool = false
var _telegraph_timer: float = 0.0
var _telegraph_pending: bool = false

var player_ref: Node2D = null
var potion_small = preload("res://src/Items/consumables/HealthPotion_Small.tscn")
var potion_large = preload("res://src/Items/consumables/HealthPotion_Large.tscn")
var stam_potion_small = preload("res://src/Items/consumables/StaminaPotion_Small.tscn")
var stam_potion_large = preload("res://src/Items/consumables/StaminaPotion_Large.tscn")
var gold_coin_scene = preload("res://src/Items/GoldCoin.tscn")

var home_chunk: Vector2i
var spawn_pos: Vector2
var is_returning: bool = false

func _ready():
	add_to_group("enemies")
	spawn_pos = global_position
	home_chunk = Vector2i(floor(global_position.x / 256.0), floor(global_position.y / 256.0))
	queue_redraw()
	
	if is_inside_tree():
		var tree = get_tree()
		if tree:
			var players = tree.get_nodes_in_group("player")
			if players.size() > 0:
				player_ref = players[0]
	
	# Exponential Scaling based on level
	if level > 1:
		var hp_scale = pow(1.35, level - 1)
		var dmg_scale = pow(1.25, level - 1)
		var exp_scale = pow(1.30, level - 1)
		
		hp *= hp_scale
		max_hp = hp
		damage_multiplier = dmg_scale
		exp_reward *= exp_scale
		
		# print("Enemy ", name, " (", entity_id, ") scaled to LVL ", level, " - HP: ", hp, " DMG x", damage_multiplier)
	
	if has_node("HPBar"):
		var hp_bar = $HPBar
		hp_bar.hide()
		
		_update_hp_bar_visual()
		
		# Add Level Label next to HPBar
		var lvl_label = Label.new()
		lvl_label.name = "LevelLabel"
		lvl_label.text = "Lv%d" % level
		# Smaller font for the small HP bars
		lvl_label.add_theme_font_size_override("font_size", 8)
		lvl_label.add_theme_color_override("font_color", Color.WHITE)
		lvl_label.add_theme_constant_override("outline_size", 2)
		lvl_label.add_theme_color_override("font_outline_color", Color.BLACK)
		
		# Position it to the left of the bar
		lvl_label.position = Vector2(hp_bar.position.x - 22, hp_bar.position.y - 2)
		add_child(lvl_label)
		lvl_label.hide()
		
		# Connect visibility to HPBar
		hp_bar.visibility_changed.connect(func(): lvl_label.visible = hp_bar.visible)

func _update_hp_bar_visual():
	if not has_node("HPBar") or not is_instance_valid(player_ref): return
	
	var lvl_diff = level - player_ref.level
	var bar_color = Color.RED # Default
	
	if lvl_diff <= -3:
		bar_color = Color.GRAY
	elif lvl_diff <= -1:
		bar_color = Color.AQUAMARINE
	elif lvl_diff == 0:
		bar_color = Color.WHITE
	elif lvl_diff <= 2:
		bar_color = Color.YELLOW
	elif lvl_diff <= 4:
		bar_color = Color.ORANGE
	else:
		bar_color = Color.PURPLE
		
	# Update Label if exists
	if has_node("LevelLabel"):
		$LevelLabel.text = "Lv%d" % level
		$LevelLabel.add_theme_color_override("font_color", bar_color)
		
		# Set Font to Calibri
		var font = SystemFont.new()
		font.font_names = PackedStringArray(["Calibri", "Sans-Serif"])
		$LevelLabel.add_theme_font_override("font", font)
		$LevelLabel.add_theme_font_size_override("font_size", 10) # Slightly larger for readability

	# Update Bar Style
	var style = StyleBoxFlat.new()
	style.bg_color = bar_color
	style.set_border_width_all(1)
	style.border_color = Color.BLACK
	$HPBar.add_theme_stylebox_override("fill", style)

func _physics_process(delta: float):
	if is_dead: return
	if not is_instance_valid(player_ref):
		player_ref = null
		if is_inside_tree():
			var players = get_tree().get_nodes_in_group("player")
			if players.size() > 0:
				player_ref = players[0]
		if not is_instance_valid(player_ref):
			return

	var to_player = player_ref.global_position - global_position
	var dist = to_player.length()
	
	# Chunk proximity logic
	var player_chunk = Vector2i(floor(player_ref.global_position.x / 256.0), floor(player_ref.global_position.y / 256.0))
	var chunk_diff = (player_chunk - home_chunk).abs()
	var is_player_nearby = chunk_diff.x <= 1 and chunk_diff.y <= 1
	var is_player_too_far = chunk_diff.x >= 2 or chunk_diff.y >= 2
	
	var move_dir = Vector2.ZERO
	
	# Behavior State Machine
	if is_player_nearby:
		is_returning = false
		if dist > stopping_dist:
			move_dir = to_player.normalized()
	elif is_player_too_far or is_returning:
		is_returning = true
		var to_home = spawn_pos - global_position
		if to_home.length() > 15.0: # Return to home threshold
			move_dir = to_home.normalized()
		else:
			is_returning = false # Arrived back at base
	
	if move_dir != Vector2.ZERO:
		# Separation: Avoid clumping with other enemies
		var separation = _get_separation_vector()
		var final_dir = (move_dir + separation * separation_weight).normalized()
		velocity = velocity.lerp(final_dir * speed, delta * 4.0)
	else:
		# Brake smoothly
		velocity = velocity.lerp(Vector2.ZERO, delta * 6.0)
	
	move_and_slide()
	
	# Cleanup if way too far (Out of active 5x5 area)
	if can_despawn and dist > 1200.0:
		queue_free()
		return
		
	# Fire pattern Logic (with SOUL-style crimson attack wind-up telegraph on Elites & Bosses!)
	if _telegraph_pending:
		_telegraph_timer -= delta
		queue_redraw()
		if _telegraph_timer <= 0.0:
			_telegraph_pending = false
			queue_redraw()
			if is_player_nearby and not is_dead:
				_fire_pattern()
		return

	fire_timer -= delta
	if fire_timer <= 0:
		fire_timer = fire_rate
		if is_player_nearby:
			if is_in_group("bosses") or is_in_group("elites"):
				_telegraph_pending = true
				_telegraph_timer = 0.28
				queue_redraw()
			else:
				_fire_pattern()

func _draw():
	# Grounded oval drop shadow beneath enemy
	var sh_r = 14.0 if is_in_group("bosses") else (10.5 if is_in_group("elites") else 7.5)
	draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.48))
	draw_circle(Vector2.ZERO, sh_r, Color(0.0, 0.0, 0.0, 0.42))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# SOUL-style crimson AoE / attack wind-up telegraph ring!
	if _telegraph_pending:
		var prog = clampf(1.0 - (_telegraph_timer / 0.28), 0.0, 1.0)
		var max_r = 28.0 if is_in_group("bosses") else 20.0
		draw_circle(Vector2(0, 3), max_r * (0.45 + 0.55 * prog), Color(0.95, 0.16, 0.18, 0.24))
		draw_arc(Vector2(0, 3), max_r, 0.0, TAU, 28, Color(1.0, 0.30, 0.24, 0.85), 1.8)

func _get_separation_vector() -> Vector2:
	var separation = Vector2.ZERO
	var neighbors = get_tree().get_nodes_in_group("enemies")
	for enemy in neighbors:
		if enemy == self or not is_instance_valid(enemy): continue
		
		var offset = global_position - enemy.global_position
		var dist = offset.length()
		
		if dist < separation_radius:
			if dist < 1.0:
				# Strong breakout force if exactly on top
				separation += Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * 15.0
			else:
				# Inverse proportional push
				separation += offset.normalized() * (separation_radius / dist)
	return separation

func _fire_pattern():
	if not is_instance_valid(player_ref): return
	
	var dist = global_position.distance_to(player_ref.global_position)
	if dist > 150.0: return 
	
	var dir = (player_ref.global_position - global_position).normalized()
	if BulletManager:
		AudioManager.play_enemy_shoot()
		var dmg = 25.0 + randf_range(-2, 2)
		BulletManager.spawn_bullet(global_position, dir, 100.0, false, 3.0, dmg)

func take_damage(amount: float):
	if is_dead: return
	hp -= amount
	print("Combat: ", name, " HIT for ", int(amount), " (HP: ", int(hp), "/", int(max_hp), ")")
	if has_node("HPBar"):
		$HPBar.value = hp
		$HPBar.show()
		_update_hp_bar_visual()
	
	_play_damage_flicker()
	if AudioManager:
		AudioManager.play_hit()

	if hp <= 0:
		is_dead = true
		died.emit(entity_id)
		_die()
		
func knockback(dir: Vector2, force: float):
	velocity = dir.normalized() * force
	# Jitter a bit to show impact
	global_position += dir.normalized() * 2.0
		
func drop_loot() -> void:
	var used_biome_table = false
	var loot_table: Array = []
	# Access WorldManager autoload dynamically at runtime to prevent cyclic compile-time reference issues
	var world_manager = get_node_or_null("/root/WorldManager")
	if world_manager:
		var biome = world_manager.get("current_biome")
		if biome:
			if is_in_group("bosses"):
				loot_table = biome.get("boss_loot_table")
			elif is_in_group("elites"):
				loot_table = biome.get("elite_loot_table")
			else:
				loot_table = biome.get("normal_loot_table")
			
		if not loot_table.is_empty():
			used_biome_table = true
			var dropped_scene = preload("res://src/Items/DroppedItem.tscn")
			for entry in loot_table:
				if not entry: continue
				
				# Filter check
				if not entry.enemy_name_filter.is_empty():
					if not entry.enemy_name_filter.to_lower() in name.to_lower():
						continue
						
				if randf() < entry.drop_chance:
					var amount = randi_range(entry.min_amount, entry.max_amount)
					for i in range(amount):
						# Calculate target position for dispersion
						var angle = randf() * TAU
						var dist = randf_range(16.0, 48.0)
						var target_pos = global_position + Vector2.RIGHT.rotated(angle) * dist
						
						if entry.is_gold:
							var coin = gold_coin_scene.instantiate()
							coin.global_position = target_pos
							get_parent().add_child(coin)
						elif entry.item:
							var item_inst = dropped_scene.instantiate()
							get_parent().add_child(item_inst)
							item_inst.setup_item(entry.item)
							item_inst.launch_item(global_position, target_pos)
							
	if not used_biome_table:
		_drop_legacy_loot()

	# SOUL-style procedural RPG Equipment drops (scales with enemy level & tier!)
	_drop_procedural_gear()

func _drop_procedural_gear() -> void:
	var parent = get_parent()
	if not parent: return
	var dropped_scene = preload("res://src/Items/DroppedItem.tscn")
	var tier := 0
	var gear_rolls := 0
	if is_in_group("bosses"):
		tier = 2
		gear_rolls = randi_range(2, 3) # Bosses shower 2-3 Rare/Epic/Legendary items!
	elif is_in_group("elites"):
		tier = 1
		if randf() < 0.65:
			gear_rolls = 1
	else:
		tier = 0
		if randf() < 0.14:
			gear_rolls = 1

	for i in range(gear_rolls):
		var gear := ItemGenerator.generate_item(max(1, level), tier)
		var item_inst = dropped_scene.instantiate()
		parent.add_child(item_inst)
		item_inst.setup_item(gear)
		var angle = randf() * TAU
		var dist = randf_range(18.0, 46.0)
		item_inst.launch_item(global_position, global_position + Vector2.RIGHT.rotated(angle) * dist)

func _drop_legacy_loot() -> void:
	if is_in_group("bosses"):
		for i in range(15):
			var coin = gold_coin_scene.instantiate()
			coin.global_position = global_position + Vector2(randf_range(-50, 50), randf_range(-50, 50))
			get_parent().add_child(coin)
		for i in range(3):
			var pot = potion_large.instantiate()
			pot.global_position = global_position + Vector2(randf_range(-40, 40), randf_range(-40, 40))
			get_parent().add_child(pot)
	elif is_in_group("elites"):
		for i in range(randi_range(2, 3)):
			var coin = gold_coin_scene.instantiate()
			coin.global_position = global_position + Vector2(randf_range(-20, 20), randf_range(-20, 20))
			get_parent().add_child(coin)
		if randf() < 0.5:
			for i in range(randi_range(0, 1)):
				var pot_scene = potion_small if randf() < 0.75 else potion_large
				var pot = pot_scene.instantiate()
				pot.global_position = global_position + Vector2(randf_range(-25, 25), randf_range(-25, 25))
				get_parent().add_child(pot)
		if randf() < 0.03:
			var sword_scene = load("res://src/Items/weapons/SimpleSword.tscn")
			if sword_scene:
				var sword = sword_scene.instantiate()
				sword.global_position = global_position + Vector2(randf_range(-15, 15), randf_range(-15, 15))
				get_parent().add_child(sword)
	else:
		# Health Potion Drop
		if randf() < 0.075:
			var pot_scene = potion_small if randf() < 0.75 else potion_large
			var pot = pot_scene.instantiate()
			pot.global_position = global_position
			get_parent().add_child(pot)
			
		# Stamina Potion Drop
		if randf() < 0.075:
			var stam_scene = stam_potion_small if randf() < 0.75 else stam_potion_large
			var stam = stam_scene.instantiate()
			stam.global_position = global_position
			get_parent().add_child(stam)
		
		# Gold Coin Drop
		if randf() < 0.40:
			var coin = gold_coin_scene.instantiate()
			coin.global_position = global_position
			get_parent().add_child(coin)

func _die():
	drop_loot()
	
	# Grant EXP to player
	_grant_exp_to_player()
	
	# Death Explosion Effect (Gory red chunks)
	_spawn_death_particles()
	
	queue_free()

func _spawn_death_particles():
	var parent = get_parent()
	if not parent: return
	
	var chunks = CPUParticles2D.new()
	chunks.emitting = false
	chunks.one_shot = true
	chunks.amount = 12
	chunks.lifetime = 0.6
	chunks.explosiveness = 1.0
	chunks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	chunks.emission_sphere_radius = 8.0
	chunks.spread = 180.0
	chunks.gravity = Vector2(0, 400)
	chunks.initial_velocity_min = 80.0
	chunks.initial_velocity_max = 160.0
	chunks.scale_amount_min = 2.0
	chunks.scale_amount_max = 5.0
	chunks.color = Color("#9e0000") # Blood Red
	
	parent.add_child(chunks)
	chunks.global_position = global_position
	chunks.emitting = true
	
	# Cleanup
	get_tree().create_timer(1.0).timeout.connect(chunks.queue_free)
	
	# Add Screenshake
	if is_instance_valid(player_ref) and player_ref.has_method("apply_screenshake"):
		player_ref.apply_screenshake(2.0, 0.1)

func _grant_exp_to_player():
	if is_instance_valid(player_ref) and player_ref.has_method("gain_exp"):
		var final_exp = exp_reward
		var lvl_diff = level - player_ref.level
		
		# Proportional Reward Multipliers
		if lvl_diff <= -3: # Easy Prey
			final_exp *= 0.1 # 90% reduction
		elif lvl_diff <= -1: # Decent
			final_exp *= 0.6 # 40% reduction
		elif lvl_diff == 0: # Even Match
			final_exp *= 1.0
		elif lvl_diff <= 2: # Tough
			final_exp *= 1.5 # 50% bonus
		elif lvl_diff <= 4: # Very Tough
			final_exp *= 2.5 # 150% bonus
		else: # Impossible
			final_exp *= 5.0 # 400% bonus
			
		player_ref.gain_exp(final_exp)

func _play_damage_flicker():
	if has_node("AnimatedSprite2D"):
		var sprite = $AnimatedSprite2D
		
		# Create a tween that will automatically be killed if the node is freed
		var tween = create_tween()
		sprite.modulate = Color(5.0, 0.0, 0.0) # Flash bright red
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
