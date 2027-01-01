extends DroppedItem
class_name StaminaPotion

@export var restore_amount: float = 20.0

func _ready():
	add_to_group("potions")
	item_resource = preload("res://src/Items/consumables/StaminaPotion_Small.tres") if restore_amount <= 20.0 else preload("res://src/Items/consumables/StaminaPotion_Large.tres")
	super._ready()
