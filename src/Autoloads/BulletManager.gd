extends Node2D

# Optimized structure for thousands of identical bullets
# We use RenderingServer to bypass standard generic Node overhead

class Bullet:
	var pos: Vector2
	var velocity: Vector2
	var lifespan: float
	var is_player_bullet: bool

var bullets: Array[Bullet] = []
var knife_texture = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0103.png") # Player Knife
var ball_texture = preload("res://src/Assets/bullet.png") # Enemy Ball

func _ready():
	pass
	
func spawn_bullet(start_pos: Vector2, direction: Vector2, speed: float, player_owned: bool, life: float = 5.0) -> void:
	var b = Bullet.new()
	b.pos = start_pos
	b.velocity = direction.normalized() * speed
	b.is_player_bullet = player_owned
	b.lifespan = life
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
			
		# Collision vs Player (Math distance squared check, approx 4 pixel radius)
		if not b.is_player_bullet and player:
			if b.pos.distance_squared_to(player_pos) < 64.0: # 8 pixel radius
				if player.has_method("take_damage"):
					player.take_damage(10.0)
				b.lifespan = 0 # Mark for deletion
		
		elif b.is_player_bullet:
			# Player bullets check vs enemies
			var enemies = get_tree().get_nodes_in_group("enemies")
			for enemy in enemies:
				if b.pos.distance_squared_to(enemy.global_position) < 64.0: # 8 pixel radius
					if enemy.has_method("take_damage"):
						enemy.take_damage(25.0)
					b.lifespan = 0
					break
		
		# Collision vs World (Walls - Layer 1)
		# IMPORTANT: We must use the player's world_2d because the game runs in a SubViewport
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
