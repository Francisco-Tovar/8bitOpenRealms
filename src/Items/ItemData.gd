extends Resource
class_name ItemData

enum ItemType {
	WEAPON,
	ARMOR,
	SHOES,
	SCROLL,
	CONSUMABLE,
	MATERIAL,
	ARTIFACT,
	HELMET,
	OFFHAND,
	RING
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
	"strength": 0,
	"dexterity": 0,
	"intellect": 0,
	"agility": 0,
	"spirit": 0,
	"vit": 0,
	"def": 0,
	"spd": 0
}

# Stat Ranges (for rolling dynamic stats)
# E.g., {"strength": Vector2i(1, 6), "max_hp": Vector2i(10, 30)}
@export var stat_ranges: Dictionary = {}

# If it's a weapon or shield
@export var base_melee_damage: float = 0.0
@export var base_ranged_damage: float = 0.0
@export var crit_bonus: float = 0.0
@export var block_bonus: float = 0.0
@export var item_level: int = 1
@export var power: String = "" # One of Power.BOOK, only on talismans and trinkets
@export var sell_value: int = 10
@export var icon_path: String = ""

@export var base_melee_damage_range: Vector2 = Vector2(0, 0)
@export var base_ranged_damage_range: Vector2 = Vector2(0, 0)

@export var has_rolled: bool = false

static func get_rarity_color(r: int) -> Color:
	match r:
		Rarity.COMMON: return Color(0.82, 0.84, 0.88)
		Rarity.UNCOMMON: return Color(0.30, 0.88, 0.42)
		Rarity.RARE: return Color(0.28, 0.62, 1.0)
		Rarity.EPIC: return Color(0.74, 0.40, 0.98)
		Rarity.LEGENDARY: return Color(1.0, 0.76, 0.18)
	return Color.WHITE

static func get_rarity_name(r: int) -> String:
	match r:
		Rarity.COMMON: return "Common"
		Rarity.UNCOMMON: return "Uncommon"
		Rarity.RARE: return "Rare"
		Rarity.EPIC: return "Epic"
		Rarity.LEGENDARY: return "Legendary"
	return "Common"

static func get_slot_type_name(t: int) -> String:
	match t:
		ItemType.WEAPON: return "Weapon"
		ItemType.ARMOR: return "Chest Armor"
		ItemType.SHOES: return "Boots"
		ItemType.SCROLL: return "Talisman"
		ItemType.ARTIFACT: return "Trinket"
		ItemType.HELMET: return "Helmet"
		ItemType.OFFHAND: return "Shield / Offhand"
		ItemType.RING: return "Ring"
		ItemType.CONSUMABLE: return "Consumable"
		ItemType.MATERIAL: return "Material"
	return "Item"

func roll_stats():
	if has_rolled: return
	
	# Roll stats from stat_ranges
	for key in stat_ranges:
		var val = stat_ranges[key]
		var min_val = 0
		var max_val = 0
		if val is Vector2i or val is Vector2:
			min_val = int(val.x)
			max_val = int(val.y)
		elif val is Array and val.size() >= 2:
			min_val = int(val[0])
			max_val = int(val[1])
		else:
			continue
			
		if min_val > max_val:
			var temp = min_val
			min_val = max_val
			max_val = temp
			
		if key == "max_hp" or key == "max_mp":
			stats[key] = float(randi_range(min_val, max_val))
		else:
			stats[key] = randi_range(min_val, max_val)
				
	# Roll melee damage range
	if base_melee_damage_range != Vector2.ZERO:
		var min_dmg = int(base_melee_damage_range.x)
		var max_dmg = int(base_melee_damage_range.y)
		if min_dmg > max_dmg:
			var temp = min_dmg
			min_dmg = max_dmg
			max_dmg = temp
		base_melee_damage = float(randi_range(min_dmg, max_dmg))
		
	# Roll ranged damage range
	if base_ranged_damage_range != Vector2.ZERO:
		var min_dmg = int(base_ranged_damage_range.x)
		var max_dmg = int(base_ranged_damage_range.y)
		if min_dmg > max_dmg:
			var temp = min_dmg
			min_dmg = max_dmg
			max_dmg = temp
		base_ranged_damage = float(randi_range(min_dmg, max_dmg))
		
	has_rolled = true

func can_be_equipped_by(character_class: String) -> bool:
	if not Job.can_use(character_class, self):
		return false
	if allowed_classes.is_empty():
		return true
	for allowed in allowed_classes:
		if allowed.to_lower() == character_class.to_lower():
			return true
	return false
