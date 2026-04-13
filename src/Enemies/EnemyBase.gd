extends CharacterBody2D

var speed = 40.0
var hp = 100.0

var fire_timer = 0.0
var fire_rate = 1.0 # Fire a pattern every 1 second

var player_ref: Node2D = null
var potion_scene = preload("res://src/Items/HealthPotion.tscn")


func _ready():
	add_to_group("enemies")
	# Wait for frame then find player by group
	await get_tree().process_frame
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player_ref = players[0]

func _physics_process(delta: float):
	# Dummy AI: Move slowly towards player if far away
	if player_ref:
		var dist = global_position.distance_to(player_ref.global_position)
		if dist > 64.0 and dist < 200.0:
			var dir = (player_ref.global_position - global_position).normalized()
			velocity = dir * speed
			move_and_slide()
			
	# Fire pattern Logic
	fire_timer -= delta
	if fire_timer <= 0:
		fire_timer = fire_rate
		_fire_pattern()

func _fire_pattern():
	if not player_ref: return
	
	var dist = global_position.distance_to(player_ref.global_position)
	if dist > 150.0: return # Only shoot if relatively near
	
	# Aim at player
	var dir = (player_ref.global_position - global_position).normalized()
	if BulletManager:
		# Shoot a single "ball" 
		BulletManager.spawn_bullet(global_position, dir, 100.0, false, 3.0)

func take_damage(amount: float):
	hp -= amount
	if has_node("HPBar"):
		$HPBar.value = hp
	if hp <= 0:
		_die()
		
func _die():
	if potion_scene and randf() < 0.05:
		var pot = potion_scene.instantiate()
		pot.global_position = global_position
		get_parent().add_child(pot)
	queue_free()
