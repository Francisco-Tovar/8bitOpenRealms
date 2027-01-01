extends DroppedItem
class_name HealthPotion

@export var heal_amount: float = 10.0

func _ready():
	add_to_group("potions")
	item_resource = preload("res://src/Items/consumables/HealthPotion_Small.tres") if heal_amount <= 10.0 else preload("res://src/Items/consumables/HealthPotion_Large.tres")
	super._ready()
