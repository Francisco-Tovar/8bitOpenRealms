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
		b.pos += b.velocity * delta
		b.lifespan -= delta
		
		# Dead timeout
		if b.lifespan <= 0:
			bullets.remove_at(idx)
			idx -= 1
			continue
			
		# Collision vs Player or Destructibles
		if not b.is_player_bullet and player:
			# Check vs Player
			if b.pos.distance_squared_to(player_pos) < 64.0: # 8 pixel radius
				if player.has_method("take_damage"):
					player.take_damage(b.damage, b.pos, false)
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
		if player and player.is_inside_tree():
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

func _draw():
	for b in bullets:
		var tex = b.texture
		if tex:
			# Draw centered
			draw_texture(tex, b.pos - Vector2(8, 8))
