extends StaticBody2D
class_name BreakableObject
## Crates, barrels and urns. Art comes from tools/build_retro_art.gd.

signal broken

const ART := "res://src/Assets/World/props/"
const KINDS := [
	{"art": "crate", "color": Color("a8703a")},
	{"art": "crate_braced", "color": Color("8a5428")},
	{"art": "barrel", "color": Color("9c5f2c")},
	{"art": "barrel_iron", "color": Color("6b7488")},
	{"art": "urn", "color": Color("b8643c")},
]
const COIN_SCENE := preload("res://src/Items/GoldCoin.tscn")
const DROP_SCENE := preload("res://src/Items/DroppedItem.tscn")
const SMALL_POTIONS := [
	preload("res://src/Items/consumables/HealthPotion_Small.tres"),
	preload("res://src/Items/consumables/StaminaPotion_Small.tres"),
]

@export var max_hp: float = 20.0
var hp: float = 20.0
var kind: int = 0
var is_broken: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("destructible")
	hp = max_hp
	kind = posmod(kind, KINDS.size())
	sprite.region_enabled = false
	sprite.texture = load(ART + str(KINDS[kind]["art"]) + ".png")
	# Stand on the bottom of the tile; taller art rises above it
	sprite.position = Vector2(0, 8 - sprite.texture.get_height() / 2.0)

func _draw() -> void:
	draw_set_transform(Vector2(0, 7), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 10.0, Color(0, 0, 0, 0.35))

func take_damage(amount: float) -> void:
	if is_broken: return
	hp -= amount
	if hp <= 0:
		break_object()
		return
	sprite.modulate = Color(3, 3, 3, 1)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.1)

func knockback(_dir: Vector2, _force: float, _stagger: float = 0.0) -> void:
	pass

func break_object() -> void:
	if is_broken: return
	is_broken = true
	broken.emit()
	collision_shape.set_deferred("disabled", true)
	_drop_contents()
	_burst(10, Vector2(60, 140), "chip_plank" if kind != 4 else "chip_shard", KINDS[kind]["color"])
	_burst(8, Vector2(30, 80), "chip_shard", (KINDS[kind]["color"] as Color).darkened(0.35))
	if AudioManager:
		AudioManager.play_at("pot_break" if kind == 4 else "box_break", global_position)
	queue_free()

func _drop_contents() -> void:
	var roll := randf()
	var drop: Node2D = null
	if roll < 0.02:
		drop = DROP_SCENE.instantiate()
		drop.item_resource = SMALL_POTIONS.pick_random()
	elif roll < 0.25:
		drop = COIN_SCENE.instantiate()
	if drop:
		drop.position = position
		get_parent().add_child.call_deferred(drop)

func _burst(amount: int, speed: Vector2, chip: String, color: Color) -> void:
	var chips := CPUParticles2D.new()
	chips.texture = load(ART + chip + ".png")
	chips.one_shot = true
	chips.amount = amount
	chips.lifetime = 0.55
	chips.explosiveness = 1.0
	chips.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	chips.emission_rect_extents = Vector2(6, 6)
	chips.direction = Vector2.UP
	chips.spread = 80.0
	chips.gravity = Vector2(0, 340)
	chips.initial_velocity_min = speed.x
	chips.initial_velocity_max = speed.y
	chips.angle_max = 360.0
	chips.angular_velocity_min = -500.0
	chips.angular_velocity_max = 500.0
	chips.color = color.lightened(0.15)
	chips.z_index = 3
	chips.position = position
	chips.finished.connect(chips.queue_free)
	get_parent().add_child(chips)
	chips.emitting = true
