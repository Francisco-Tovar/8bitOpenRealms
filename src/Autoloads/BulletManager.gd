extends Node2D

# Optimized structure for thousands of identical bullets
# We use CanvasItem commands to minimize Node overhead

class Bullet:
	var pos: Vector2
	var velocity: Vector2
	var lifespan: float
	var is_player_bullet: bool
	var is_crit: bool = false
	var damage: float = 25.0
	var texture: Texture2D
	# Shots of the hero's bow or staff (spawn_shot)
	var on_hit: Callable
	var pierce: int = 0
	var struck: Array[Node2D] = []
	var glow: Color = Color.TRANSPARENT # A burning bolt instead of an arrow
	var size: float = 3.5
	var spin: float = 0.0 # Turns per second of a thrown weapon
	var tint: Color = Color.WHITE
	var trail: float = 0.0 # A fully drawn arrow leaves a streak of light, 0 to 1
	var homing: float = 0.0 # How sharply it turns towards the nearest foe
	var ghostly: bool = false # Flies through walls
	var on_end: Callable # Gets the place where it ended: in a foe, at a wall or in the air

var bullets: Array[Bullet] = []
var knife_texture = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0103.png") # Player Knife
var ball_texture = preload("res://src/Assets/bullet.png") # Enemy Ball
var sword_texture = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0106.png") # Player Sword

func spawn_bullet(start_pos: Vector2, direction: Vector2, speed: float, player_owned: bool, life: float = 5.0, dmg: float = 25.0, tex_override: Texture2D = null, is_crit: bool = false) -> void:
	var b = Bullet.new()
	b.pos = start_pos
	b.velocity = direction.normalized() * speed
	b.is_player_bullet = player_owned
	b.lifespan = life
	b.damage = dmg
	b.is_crit = is_crit
	
	if tex_override:
		b.texture = tex_override
	else:
		b.texture = knife_texture if player_owned else ball_texture
		
	bullets.append(b)

var arrow_texture = preload("res://src/Assets/Characters/WARRIOR_RETRO/weapon_arrow.png")

## An arrow or bolt of the hero. `on_hit` gets each body it strikes, `pierce` more than the first one.
func spawn_shot(from: Vector2, dir: Vector2, speed: float, reach: float, pierce: int, on_hit: Callable) -> Bullet:
	spawn_bullet(from, dir, speed, true, reach / speed, 0.0, arrow_texture)
	var shot: Bullet = bullets.back()
	shot.on_hit = on_hit
	shot.pierce = pierce
	return shot

func _physics_process(delta: float) -> void:
	var player = null
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player = players[0]
		
	var player_pos = player.global_position if player else Vector2.ZERO
	
	var idx = bullets.size() - 1
	while idx >= 0:
		if idx >= bullets.size(): 
			break
		var b = bullets[idx]
		if b.homing > 0.0:
			_seek(b, delta)
		b.pos += b.velocity * delta
		b.lifespan -= delta
		
		# Dead timeout
		if b.lifespan <= 0:
			bullets.remove_at(idx)
			if b.on_end.is_valid():
				b.on_end.call(b.pos)
			idx -= 1
			continue
			
		# Collision vs Player or Destructibles
		if not b.is_player_bullet and player:
			# Check vs Player
			if b.pos.distance_squared_to(player_pos) < 64.0: # 8 pixel radius
				if player.has_method("take_damage"):
					# Report where the shot came from, so the guard arc can judge it
					player.take_damage(b.damage, player_pos - b.velocity.normalized() * 24.0, false)
				b.lifespan = 0
			elif _hits_skeleton(b):
				b.lifespan = 0
			else:
				# Check vs Destructibles
				var destructibles = get_tree().get_nodes_in_group("destructible")
				for dest in destructibles:
					if b.pos.distance_to(dest.global_position) < 12.0: # Standard radius
						if dest.has_method("take_damage"):
							dest.take_damage(b.damage)
						b.lifespan = 0
						break
		
		elif b.is_player_bullet:
			# Player bullets check vs enemies and destructibles
			var targets = get_tree().get_nodes_in_group("enemies")
			targets.append_array(get_tree().get_nodes_in_group("destructible"))
			for enemy in targets:
				var hitbox_radius = 12.0
				if enemy.is_in_group("bosses"):
					hitbox_radius = 48.0 # Large hitbox for bosses
				elif enemy.is_in_group("elites"):
					hitbox_radius = 32.0
					
				if b.on_hit.is_valid():
					# A shot has to touch the body, not the big circle that the old knives use
					if enemy.is_in_group("bosses"):
						hitbox_radius = 30.0
					elif enemy.is_in_group("elites"):
						hitbox_radius = 20.0
					if not enemy in b.struck and b.pos.distance_to(enemy.global_position) < hitbox_radius:
						b.struck.append(enemy)
						b.on_hit.call(enemy)
						if b.struck.size() > b.pierce:
							b.lifespan = 0
							break
					continue
				if b.pos.distance_to(enemy.global_position) < hitbox_radius:
					if enemy.has_method("take_damage"):
						enemy.take_damage(b.damage)
						if StatBus:
							var col = Color(1.0, 0.80, 0.22) if b.is_crit else Color.WHITE
							var txt = str(int(round(b.damage))) + ("!" if b.is_crit else "")
							StatBus.spawn_text.emit(enemy.global_position, txt, col, b.is_crit)
							if not enemy.is_in_group("destructible"):
								StatBus.spawn_blood.emit(enemy.global_position, int(b.damage))
					b.lifespan = 0
					break
		
		# Collision vs World (Layer 1)
		if player and player.is_inside_tree() and not b.ghostly:
			var world = player.get_world_2d()
			if world:
				var space_state = world.direct_space_state
				var query = PhysicsPointQueryParameters2D.new()
				query.position = b.pos
				query.collision_mask = 1 
				var result = space_state.intersect_point(query, 1)
				if not result.is_empty():
					b.lifespan = 0
			
		idx -= 1
	
	queue_redraw()

## Skeletons that fight for the hero catch what flies at them.
func _hits_skeleton(shot: Bullet) -> bool:
	for helper: HeroHelper in get_tree().get_nodes_in_group("helpers"):
		if helper.can_be_hit() and shot.pos.distance_squared_to(helper.global_position) < 64.0:
			helper.take_damage(shot.damage)
			return true
	return false

func _seek(shot: Bullet, delta: float) -> void:
	var goal: Node2D = null
	for foe: Node2D in get_tree().get_nodes_in_group("enemies"):
		if not foe in shot.struck and shot.pos.distance_to(foe.global_position) < 260.0:
			if goal == null or shot.pos.distance_squared_to(foe.global_position) < shot.pos.distance_squared_to(goal.global_position):
				goal = foe
	if goal:
		var turn := shot.velocity.angle_to(goal.global_position - shot.pos)
		shot.velocity = shot.velocity.rotated(clampf(turn, -shot.homing * delta, shot.homing * delta))

var renderer: Node2D # The one in the world that shows them (BulletRenderer)

func _draw() -> void:
	if not is_instance_valid(renderer): # Scenes without a world, like the sizing test
		draw_shots(self)

const SHINE := 1.6 # The hero's own shots stay easy to see in the dark

func draw_shots(canvas: CanvasItem) -> void:
	for b in bullets:
		if b.glow.a > 0.0:
			var glow := Color(b.glow * SHINE, 1.0)
			var dir := b.velocity.normalized()
			for i in 5: # Tail
				canvas.draw_circle((b.pos - dir * (i + 1) * 3.0).round(), b.size * (1.0 - i * 0.17), Color(glow, 0.42 - i * 0.08))
			canvas.draw_circle(b.pos.round(), b.size + 1.5, Color(glow, 0.35))
			canvas.draw_circle(b.pos.round(), b.size, glow)
			canvas.draw_circle(b.pos.round(), b.size * 0.5, Color(Color.WHITE * SHINE, 1.0))
		elif b.on_hit.is_valid():
			canvas.draw_set_transform(b.pos.round(), snappedf(b.velocity.angle(), PI / 16.0))
			canvas.draw_line(Vector2(-16, 0), Vector2(-6, 0), Color(b.tint, 0.22), 1.0)
			if b.trail > 0.0:
				for i in 4:
					canvas.draw_line(Vector2(-14 - 14 * i * b.trail, 0), Vector2(6 - 14 * i * b.trail, 0), Color(Color(1.0, 0.86, 0.45) * SHINE, 0.6 - 0.14 * i), 4.0 - i)
			if b.spin > 0.0: # In steps of 45 degrees, like the weapon in his hand
				canvas.draw_set_transform(b.pos.round(), snappedf(b.velocity.angle() - b.lifespan * b.spin * TAU * signf(b.velocity.x + 0.01), PI / 4.0))
			canvas.draw_texture(b.texture, -b.texture.get_size() / 2.0, Color(b.tint * SHINE, 1.0))
		elif b.texture: # Enemy shots, and the old knives, which point upward in their picture
			canvas.draw_set_transform(b.pos, b.velocity.angle() + PI / 2.0 if b.is_player_bullet else 0.0)
			canvas.draw_texture_rect(b.texture, Rect2(-8, -8, 16, 16), false)
		canvas.draw_set_transform(Vector2.ZERO)
