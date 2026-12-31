extends StaticBody2D
class_name BreakableObject

@export var max_hp: float = 20.0
var hp: float = 20.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var is_broken: bool = false

const SOUL_PROPS_TEX: Texture2D = preload("res://src/Assets/World/soul_dungeon_tileset.png")

func _ready():
	add_to_group("destructible")
	hp = max_hp
	
	if sprite:
		sprite.texture = SOUL_PROPS_TEX
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.region_enabled = true
		var h: int = abs(hash(Vector2i(int(position.x), int(position.y))))
		if (h % 2) == 0:
			sprite.region_rect = Rect2(3 * 16, 5 * 16, 16, 16) # (3, 5) oak crate
		else:
			sprite.region_rect = Rect2(3 * 16, 6 * 16, 16, 16) # (3, 6) iron-banded barrel

func take_damage(amount: float):
	if is_broken: return
	hp -= amount
	
	# Flash white
	if sprite:
		sprite.modulate = Color(10, 10, 10, 1)
		var tween = create_tween()
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
	
	# Shake effect
	var shake_tween = create_tween()
	var orig_pos = sprite.position
	shake_tween.tween_property(sprite, "position", orig_pos + Vector2(2, 0), 0.03)
	shake_tween.tween_property(sprite, "position", orig_pos + Vector2(-2, 0), 0.03)
	shake_tween.tween_property(sprite, "position", orig_pos, 0.03)
	
	if hp <= 0:
		break_object()

func knockback(dir: Vector2, force: float):
	# Destructibles don't move, but we can shake them more based on knockback
	pass

const COIN_SCENE = preload("res://src/Items/GoldCoin.tscn")
const SIMPLE_SWORD = preload("res://src/Items/weapons/SimpleSword.tscn")
const POTION_SMALL = preload("res://src/Items/consumables/HealthPotion_Small.tscn")
const POTION_LARGE = preload("res://src/Items/consumables/HealthPotion_Large.tscn")
const STAM_POTION_SMALL = preload("res://src/Items/consumables/StaminaPotion_Small.tscn")
const STAM_POTION_LARGE = preload("res://src/Items/consumables/StaminaPotion_Large.tscn")

func break_object():
	if is_broken: return
	is_broken = true
	
	# Drops
	var roll = randf()
	var drop_scene = null
	
	if roll < 0.002:
		drop_scene = SIMPLE_SWORD
	elif roll < 0.007:
		drop_scene = POTION_LARGE if randf() < 0.5 else STAM_POTION_LARGE
	elif roll < 0.017:
		drop_scene = POTION_SMALL if randf() < 0.5 else STAM_POTION_SMALL
	elif roll < 0.282:
		drop_scene = COIN_SCENE
		
	if drop_scene:
		var drop = drop_scene.instantiate()
		drop.position = position # Use local position since they share the same parent
		get_parent().call_deferred("add_child", drop)
		
	# Wood splinters effect
	var splinters = CPUParticles2D.new()
	
	if AudioManager:
		AudioManager.play_box_break()
		
	splinters.emitting = false
	splinters.one_shot = true
	splinters.amount = 8
	splinters.lifetime = 0.5
	splinters.explosiveness = 0.9
	splinters.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	splinters.emission_rect_extents = Vector2(6, 6)
	splinters.direction = Vector2(0, -1)
	splinters.spread = 180.0
	splinters.gravity = Vector2(0, 300)
	splinters.initial_velocity_min = 60.0
	splinters.initial_velocity_max = 140.0
	splinters.scale_amount_min = 2.0
	splinters.scale_amount_max = 4.0
	splinters.color = Color("#8B5A2B") # Wood brown
	
	get_parent().add_child(splinters)
	splinters.global_position = global_position
	splinters.emitting = true
	
	# Cleanup particle node after it finishes
	get_tree().create_timer(1.0).timeout.connect(splinters.queue_free)

	if StatBus:
		StatBus.spawn_text.emit(global_position, "CRASH!", Color.LIGHT_GRAY, true)
		
	# Disable collision immediately
	collision_shape.set_deferred("disabled", true)
	
	# Fade out
	if sprite:
		var tween = create_tween()
		tween.tween_property(sprite, "scale", Vector2.ZERO, 0.15)
		tween.tween_property(sprite, "modulate:a", 0.0, 0.15)
		tween.tween_callback(queue_free)
	else:
		queue_free()
