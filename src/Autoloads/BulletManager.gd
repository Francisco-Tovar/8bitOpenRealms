extends Node2D

# Optimized structure for thousands of identical bullets
# We use RenderingServer to bypass standard generic Node overhead

class Bullet:
    var pos: Vector2
    var velocity: Vector2
    var lifespan: float
    var is_player_bullet: bool

var bullets: Array[Bullet] = []
var bullet_texture = preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0089.png") # Potion/orb as bullet currently
var bullet_rid: RID

func _ready():
    # Load texture to GPU
    bullet_rid = bullet_texture.get_rid()
    
func spawn_bullet(start_pos: Vector2, direction: Vector2, speed: float, player_owned: bool, life: float = 5.0) -> void:
    var b = Bullet.new()
    b.pos = start_pos
    b.velocity = direction.normalized() * speed
    b.is_player_bullet = player_owned
    b.lifespan = life
    bullets.append(b)

func _physics_process(delta: float) -> void:
    var player = null
    var world_root = get_tree().root.get_node_or_null("Main/GameLayer/TubeContainer/GameViewport/WorldRoot")
    if world_root and world_root.has_node("Player"):
        player = world_root.get_node("Player")
        
    var player_pos = player.global_position if player else Vector2.ZERO
    
    var idx = bullets.size() - 1
    while idx >= 0:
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
            if b.pos.distance_squared_to(player_pos) < 16.0:
                print("PLAYER HIT BY BULLET!")
                # if StatBus: StatBus.hp_changed.emit(...) # Later feature
                b.lifespan = 0 # Mark for deletion
            
        idx -= 1
        
    queue_redraw()

func _draw() -> void:
    if bullets.is_empty(): return
    
    # Batch render all bullets directly to canvas
    for b in bullets:
        RenderingServer.canvas_item_add_texture_rect(
            get_canvas_item(), 
            Rect2(b.pos - Vector2(8, 8), Vector2(16, 16)), 
            bullet_rid
        )
