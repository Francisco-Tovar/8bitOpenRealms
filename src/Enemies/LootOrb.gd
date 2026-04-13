extends Area2D

# 0: White (Common), 1: Green (Uncommon), 2: Blue (Rare), 3: Purple (Epic)
var rarity: int = 0 
var item_value: float = 1.0

var popup_scene = null # Implement floating text later if needed

func _ready():
    # Automatically assign color based on chance
    var chance = randf()
    if chance > 0.95:
        rarity = 3 # 5% Epic
        $Sprite2D.modulate = Color(0.6, 0.2, 0.8)
        item_value = 10.0
    elif chance > 0.80:
        rarity = 2 # 15% Rare
        $Sprite2D.modulate = Color(0.2, 0.4, 0.9)
        item_value = 5.0
    elif chance > 0.40:
        rarity = 1 # 40% Uncommon
        $Sprite2D.modulate = Color(0.2, 0.8, 0.2)
        item_value = 2.0
    else:
        rarity = 0 # 40% Common
        $Sprite2D.modulate = Color(1.0, 1.0, 1.0)
        item_value = 1.0
        
    # Scale based on rarity
    scale = Vector2(1.0 + (rarity * 0.2), 1.0 + (rarity * 0.2))

    body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
    if body.name == "Player":
        print("Loot Collected! Value: ", item_value, " Rarity: ", rarity)
        # AudioManager.play("loot_pickup")
        queue_free()
