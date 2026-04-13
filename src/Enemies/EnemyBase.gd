extends CharacterBody2D

var speed = 40.0
var hp = 100.0

var fire_timer = 0.0
var fire_rate = 1.0 # Fire a pattern every 1 second

var player_ref: Node2D = null
var orb_scene = preload("res://src/Enemies/LootOrb.tscn")


func _ready():
    # Wait for frame to let WorldManager build chunks, then find player
    await get_tree().process_frame
    var world_root = get_tree().root.get_node_or_null("Main/GameLayer/TubeContainer/GameViewport/WorldRoot")
    if world_root and world_root.has_node("Player"):
        player_ref = world_root.get_node("Player")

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
    # Circle pattern: spawn 8 bullets in a ring
    var bullets = 8
    var angle_step = PI * 2.0 / bullets
    for i in range(bullets):
        var dir = Vector2(cos(i * angle_step), sin(i * angle_step))
        if BulletManager:
            BulletManager.spawn_bullet(global_position, dir, 80.0, false, 5.0)

func take_damage(amount: float):
    hp -= amount
    if hp <= 0:
        _die()
        
func _die():
    if orb_scene:
        var orb = orb_scene.instantiate()
        orb.global_position = global_position
        get_parent().add_child(orb)
    queue_free()
