extends Resource
class_name ItemData

enum ItemType {
	WEAPON,
	ARMOR,
	SHOES,
	SCROLL,
	CONSUMABLE,
	MATERIAL,
	ARTIFACT
}

enum Rarity {
	COMMON,
	UNCOMMON,
	RARE,
	EPIC,
	LEGENDARY
}

@export var id: String = ""
@export var name: String = "Unknown Item"
@export var icon: Texture2D = null
@export var type: ItemType = ItemType.MATERIAL
@export var rarity: Rarity = Rarity.COMMON

@export_multiline var description: String = ""
@export var allowed_classes: Array[String] = [] # "Knight", "Mage", etc. Empty = all classes.
@export var visual_scale: float = 1.0

# Stacking
@export var max_stack: int = 1

# Stat Modifiers
@export var stats: Dictionary = {
	"max_hp": 0.0,
	"max_mp": 0.0,
	"att": 0,
	"def": 0,
	"spd": 0,
	"dex": 0,
	"vit": 0,
	"wis": 0
}

# If it's a weapon
@export var base_melee_damage: float = 0.0
@export var base_ranged_damage: float = 0.0

func can_be_equipped_by(character_class: String) -> bool:
	if allowed_classes.is_empty():
		return true
	for allowed in allowed_classes:
		if allowed.to_lower() == character_class.to_lower():
			return true
	return false
