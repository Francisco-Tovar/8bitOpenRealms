extends CharacterBody2D
class_name EnemyBase

var speed = 40.0
var hp = 100.0
var max_hp = 100.0
var stopping_dist = 32.0
const OPEN_TIME := 2.0
const OPEN_BONUS := 1.5
const OPEN_COLOR := Color(0.78, 0.42, 1.0)
const HEAVY := 0.3 # A knock that staggers him this long stops what he is doing
const BAIT_REACH := 170.0
const BAIT_LEAD := 50.0 # A skeleton may be this much further away than the hero and still be the one he goes for
var exp_reward: float = 15.0
var first_kill: String = "" # Key in TalentComponent.FIRSTS
var entity_id: String = "" # Used for state persistence

# Progression Stats
var level: int = 1
var damage_multiplier: float = 1.0
# Anti-Stacking Stats
var separation_radius: float = 28.0
var separation_weight: float = 2.5

## The hero grows with his level, and on top of that his gear gets rarer and his talents more. Foes make up
## for both: the first part is his level, the second his gear and talents. Measured with tools/benchmark_builds.gd.
static func health_growth(lvl: int) -> float:
	return (1.0 + 0.30 * (lvl - 1)) * (1.0 + 0.075 * (lvl - 1))

static func damage_growth(lvl: int) -> float:
	return (1.0 + 0.32 * (lvl - 1)) * (1.0 + 0.01 * pow(lvl - 1, 1.5))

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
var _stagger_timer: float = 0.0 # Thrown off balance: slides, does not walk or attack
var _telegraph_pending: bool = false # About to shoot: he lights up
var _cast: Telegraph = null # The ground he is about to hit

# What the hero's talents can do to it. Bosses are never held, and slowed only half as much.
var _dot_pool: float = 0.0 # Damage still to come from bleeding, burning or poison ...
var _dot_time: float = 0.0 # ... over this many seconds
var _dot_wait: float = 0.0
var _dot_color := Color.WHITE
var _slow_by: float = 0.0
var _slow_time: float = 0.0
var _slow_color := Color.WHITE
var _hold_time: float = 0.0
var _hold_look: String = "" # One of Affliction.LOOKS
var _affliction: Affliction = null
var brittle: bool = false # Frozen: takes a quarter more damage
var takes := 1.0 # Share of every blow that gets through his shell
var _open_time := 0.0 # Interrupted: stands there helpless this much longer, and takes more
var gore := Color("9e0000")

var player_ref: Node2D = null
var _bait: HeroHelper = null # A skeleton that has drawn his attention away from the hero
var _look_around := 0.0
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
	
	if level > 1:
		hp *= health_growth(level)
		max_hp = hp
		damage_multiplier = damage_growth(level)
		exp_reward *= pow(level, 0.9)

	if has_node("HPBar"):
		var hp_bar = $HPBar
		hp_bar.max_value = max_hp
		hp_bar.value = hp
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
	if _open_time > 0.0:
		bar_color = OPEN_COLOR
		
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

func bleed(amount: float, color: Color) -> void:
	_dot_pool += amount
	_dot_time = 3.0
	_dot_color = color

func chill(by: float, seconds: float, color := Color(0.6, 0.85, 1.3)) -> void:
	_slow_by = maxf(_slow_by, by * (0.5 if is_in_group("bosses") else 1.0))
	_slow_time = maxf(_slow_time, seconds)
	_slow_color = color

func hold(seconds: float, look: String) -> void:
	if is_in_group("bosses"):
		chill(0.5, seconds)
		return
	_hold_time = maxf(_hold_time, seconds * (0.6 if is_in_group("elites") else 1.0))
	_hold_look = look
	brittle = look == "ice"

func is_weakened() -> bool:
	return _dot_time > 0.0 or _slow_time > 0.0 or _hold_time > 0.0

## Share of a blow that gets through to him.
func frailty() -> float:
	return takes * (OPEN_BONUS if _open_time > 0.0 else 1.0)

func _suffer(delta: float) -> void:
	if _open_time > 0.0:
		_open_time -= delta
		queue_redraw()
		if _open_time <= 0.0:
			_update_hp_bar_visual()
	_slow_time = maxf(0.0, _slow_time - delta)
	if _slow_time <= 0.0:
		_slow_by = 0.0
	_hold_time = maxf(0.0, _hold_time - delta)
	if _hold_time <= 0.0:
		brittle = false
	if _dot_time > 0.0:
		_dot_time -= delta
		_dot_wait -= delta
		if _dot_wait <= 0.0 or _dot_time <= 0.0:
			_dot_wait = 0.5
			var bite := _dot_pool * minf(1.0, 0.5 / maxf(0.5, _dot_time + 0.5))
			_dot_pool -= bite
			StatBus.spawn_text.emit(global_position + Vector2(0, -8), str(maxi(1, int(round(bite)))), _dot_color, false)
			var hero := player_ref as PlayerBase if is_instance_valid(player_ref) else null
			take_damage(bite)
			if is_dead:
				if hero:
					hero._on_enemy_slain(global_position)
				return
		if _dot_time <= 0.0:
			_dot_pool = 0.0
	if _hold_time > 0.0 and _affliction == null:
		_affliction = Affliction.new()
		add_child(_affliction)
		if is_in_group("elites"):
			_affliction.scale = Vector2(1.5, 1.5)
	if _affliction:
		_affliction.show_as(_hold_look if _hold_time > 0.0 else "")
	if has_node("AnimatedSprite2D"):
		var glow := Color.WHITE
		if _open_time > 0.0:
			glow = Color(1.35, 0.75, 1.9)
		elif _telegraph_pending:
			glow = glow.lerp(Color(2.2, 1.9, 1.5), clampf(1.0 - _telegraph_timer / 0.28, 0.0, 1.0))
		$AnimatedSprite2D.self_modulate = _slow_color if _slow_time > 0.0 and _hold_time <= 0.0 else glow

func _physics_process(delta: float):
	if is_dead: return
	_suffer(delta)
	if is_dead: return
	if _hold_time > 0.0:
		_interrupt()
		velocity = Vector2.ZERO
		return
	if _stagger_timer > 0.0:
		_stagger_timer -= delta
		velocity = velocity.lerp(Vector2.ZERO, minf(1.0, delta * 7.0))
		move_and_slide()
		return
	if not is_instance_valid(player_ref):
		player_ref = null
		if is_inside_tree():
			var players = get_tree().get_nodes_in_group("player")
			if players.size() > 0:
				player_ref = players[0]
		if not is_instance_valid(player_ref):
			return

	if is_casting(): # He stands still and winds up
		velocity = velocity.lerp(Vector2.ZERO, minf(1.0, delta * 10.0))
		move_and_slide()
		if has_node("AnimatedSprite2D"):
			var wound := 1.0 - _cast.left() / _cast.time
			$AnimatedSprite2D.offset = (-_cast.dir * 3.0 * wound if _cast.shape in [Telegraph.CONE, Telegraph.LANE] else Vector2(0, -6.0 * wound)).round()
		return

	if _open_time > 0.0:
		velocity = velocity.lerp(Vector2.ZERO, minf(1.0, delta * 8.0))
		move_and_slide()
		return

	_look_around -= delta
	if _look_around <= 0.0:
		_look_around = randf_range(0.3, 0.5)
		_bait = _find_bait()
	var to_player = target().global_position - global_position
	var dist = to_player.length()
	
	# Chunk proximity logic
	var player_chunk = Vector2i(floor(player_ref.global_position.x / 256.0), floor(player_ref.global_position.y / 256.0))
	var chunk_diff = (player_chunk - home_chunk).abs()
	var is_player_nearby = chunk_diff.x <= 1 and chunk_diff.y <= 1
	var is_player_too_far = chunk_diff.x >= 2 or chunk_diff.y >= 2
	var lost_sight: bool = player_ref is PlayerBase and player_ref.is_hidden()
	if lost_sight: # Stands there and looks around
		is_player_nearby = false
	
	var move_dir = Vector2.ZERO
	
	# Behavior State Machine
	if is_player_nearby:
		is_returning = false
		move_dir = _way(to_player, dist)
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
		velocity = velocity.lerp(final_dir * speed * (1.0 - _slow_by), delta * 4.0)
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

	if lost_sight:
		return
	fire_timer -= delta * (1.0 - _slow_by)
	if fire_timer <= 0:
		fire_timer = fire_rate
		if is_player_nearby:
			if is_in_group("bosses") or is_in_group("elites"):
				_telegraph_pending = true
				_telegraph_timer = 0.28
				AudioManager.play_at("charge", global_position)
				queue_redraw()
			else:
				_fire_pattern()

func _draw():
	# Grounded oval drop shadow beneath enemy
	var sh_r = 14.0 if is_in_group("bosses") else (10.5 if is_in_group("elites") else 7.5)
	draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.48))
	draw_circle(Vector2.ZERO, sh_r, Color(0.0, 0.0, 0.0, 0.42))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _open_time > 0.0: # How long he stays open
		var wide := roundf(sh_r * 1.4)
		draw_rect(Rect2(-wide - 1, 13, wide * 2 + 2, 4), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(-wide, 14, roundf(wide * 2 * _open_time / OPEN_TIME), 2), OPEN_COLOR)

# --- Blows that are shown on the ground first -----------------------------------------

func is_casting() -> bool:
	return is_instance_valid(_cast) and _cast.is_open()

## Lays out the ground he is going to hit, and winds up for it. A freeze or a heavy knock stops him.
func cast(zone: Telegraph, at := global_position) -> void:
	_drop_cast()
	_cast = lay(zone, at)
	zone.struck.connect(_lunge.bind(zone))
	AudioManager.play_at("charge", global_position)

## One more piece of ground that goes with it.
func lay(zone: Telegraph, at: Vector2) -> Telegraph:
	zone.by = self
	zone.damage *= damage_multiplier
	get_parent().add_child(zone)
	zone.global_position = at.round()
	zone.look_around()
	return zone

func _drop_cast() -> void:
	if is_casting():
		_cast.call_off()
		if has_node("AnimatedSprite2D"):
			$AnimatedSprite2D.offset = Vector2.ZERO
	_cast = null

## Stopped in the middle of it: for a moment he is open to everything.
func _interrupt() -> void:
	if not is_casting():
		return
	_drop_cast()
	_telegraph_pending = false
	_open_time = OPEN_TIME
	_update_hp_bar_visual()
	StatBus.spawn_text.emit(global_position + Vector2(0, -18), "INTERRUPTED!", OPEN_COLOR, true)
	AudioManager.play_at("interrupt", global_position)

func _lunge(zone: Telegraph) -> void:
	if not has_node("AnimatedSprite2D"):
		return
	$AnimatedSprite2D.offset = (zone.dir * 7.0).round() if zone.shape in [Telegraph.CONE, Telegraph.LANE] else Vector2(0, 2)
	create_tween().tween_property($AnimatedSprite2D, "offset", Vector2.ZERO, 0.18)

## How far he can go that way before there is a wall.
func _room(way: Vector2, most: float) -> float:
	var ray := PhysicsRayQueryParameters2D.create(global_position, global_position + way * most, 1)
	var wall := get_world_2d().direct_space_state.intersect_ray(ray)
	return most if wall.is_empty() else global_position.distance_to(wall["position"])

## Which way he walks to get at somebody.
func _way(to_goal: Vector2, dist: float) -> Vector2:
	return to_goal.normalized() if dist > stopping_dist else Vector2.ZERO

## Whom he goes for: the hero, or a skeleton that stands in his way.
func target() -> Node2D:
	return _bait if is_instance_valid(_bait) and _bait.can_be_hit() else player_ref

## The closest skeleton, if it is not much further away than the hero. Bosses only care about him.
func _find_bait() -> HeroHelper:
	if is_in_group("bosses"):
		return null
	var best: HeroHelper = null
	var nearest := minf(BAIT_REACH, global_position.distance_to(player_ref.global_position) + BAIT_LEAD)
	for helper: HeroHelper in get_tree().get_nodes_in_group("helpers"):
		var far := global_position.distance_to(helper.global_position)
		if far < nearest and helper.can_be_hit():
			nearest = far
			best = helper
	return best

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
	
	var dist = global_position.distance_to(target().global_position)
	if dist > 150.0: return 
	
	var dir = (target().global_position - global_position).normalized()
	if BulletManager:
		AudioManager.play_at("enemy_shoot", global_position)
		var dmg = 25.0 + randf_range(-2, 2)
		BulletManager.spawn_bullet(global_position, dir, 100.0, false, 3.0, dmg)

func take_damage(amount: float):
	if is_dead: return
	hp -= amount
	if has_node("HPBar"):
		$HPBar.value = hp
		$HPBar.show()
		_update_hp_bar_visual()
	
	_play_damage_flicker()
	if AudioManager:
		AudioManager.play_at("hit", global_position)

	if hp <= 0:
		is_dead = true
		died.emit(entity_id)
		_die()
		
func knockback(dir: Vector2, force: float, stagger: float = 0.1):
	# Bosses shrug it off, elites half of it
	if is_in_group("bosses"):
		return
	if is_casting():
		if stagger < HEAVY:
			return # Too light to put him off
		_interrupt()
	stagger *= 0.5 if is_in_group("elites") else 1.0
	_stagger_timer = maxf(_stagger_timer, stagger)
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
							coin.value = 1 + level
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
		gear_rolls = randi_range(1, 2)
	elif is_in_group("elites"):
		tier = 1
		if randf() < 0.25:
			gear_rolls = 1
	else:
		tier = 0
		if randf() < 0.03:
			gear_rolls = 1

	var finds: Array[ItemData] = []
	for i in range(gear_rolls):
		finds.append(ItemGenerator.generate_item(max(1, level), tier))
	if tier == 2 and randf() < ItemGenerator.BOSS_RELIC:
		finds.append(ItemGenerator.generate_item(max(1, level), tier, -1, [ItemData.ItemType.SCROLL, ItemData.ItemType.ARTIFACT].pick_random()))
	if tier == 2 and randf() < Job.gem_chance(WorldManager.bosses_slain):
		finds.append(load(Job.GEM))
		StatBus.spawn_text.emit(global_position, "A LifeGem!", Color(1.0, 0.45, 0.55), true)
	for gear in finds:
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
	AudioManager.play_at("die", global_position)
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
	chunks.color = gore
	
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
		if player_ref.talents.award_first(first_kill):
			StatBus.spawn_text.emit(player_ref.global_position, "FIRST %s SLAIN! (+1 Talent Pt)" % str(TalentComponent.FIRSTS[first_kill]).to_upper(), Color.GOLD, true)

func _play_damage_flicker():
	if has_node("AnimatedSprite2D"):
		var sprite = $AnimatedSprite2D
		
		# Create a tween that will automatically be killed if the node is freed
		var tween = create_tween()
		sprite.modulate = Color(5.0, 0.0, 0.0) # Flash bright red
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
