extends RefCounted
class_name ItemGenerator
## SOUL-style procedural RPG gear generator with Prefix + Base + Suffix ("of the Bear/Tiger/Falcon...")
## Every icon_path points to an existing imported texture under res://src/Assets/INVENTORY ICONS/

const BASE_TEMPLATES := [
	# WEAPONS (Slot 0)
	{"slot": ItemData.ItemType.WEAPON, "name": "Iron Broadsword", "icon": "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 1.png", "melee": 8.0, "stat": "att", "base_val": 2, "desc": "Balanced steel blade forged for frontline warriors."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Knight's Longsword", "icon": "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 4.png", "melee": 11.0, "stat": "att", "base_val": 3, "desc": "Long reach and keen edge favored by veteran vanguards."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Crimson Greatsword", "icon": "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 8.png", "melee": 15.0, "stat": "att", "base_val": 4, "desc": "Heavy two-handed blade that cleaves through ranks."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Battle Cleaver", "icon": "res://src/Assets/INVENTORY ICONS/AXES/AXE 3.png", "melee": 13.0, "stat": "att", "base_val": 3, "crit": 0.03, "desc": "Brutal bearded axe built for critical strikes."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Executioner Greataxe", "icon": "res://src/Assets/INVENTORY ICONS/AXES/AXE 7.png", "melee": 17.0, "stat": "att", "base_val": 4, "crit": 0.04, "desc": "Massive double-bit axe that punishes wounded foes."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Siege Warhammer", "icon": "res://src/Assets/INVENTORY ICONS/HAMMERS/HAMMER 5.png", "melee": 16.0, "stat": "vit", "base_val": 3, "desc": "Crushing warhammer that staggers armored targets."},

	# SHIELDS / OFFHAND (Slot 6)
	{"slot": ItemData.ItemType.OFFHAND, "name": "Oak Buckler", "icon": "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 1.png", "stat": "def", "base_val": 2, "block": 0.08, "desc": "Light buckler ideal for swift sword parries."},
	{"slot": ItemData.ItemType.OFFHAND, "name": "Iron Targe", "icon": "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 2.png", "stat": "dex", "base_val": 2, "block": 0.10, "desc": "Compact strapped targe built for agile parrying."},
	{"slot": ItemData.ItemType.OFFHAND, "name": "Ironbound Kite Shield", "icon": "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 3.png", "stat": "def", "base_val": 4, "block": 0.14, "desc": "Reinforced kite shield that absorbs heavy blows."},
	{"slot": ItemData.ItemType.OFFHAND, "name": "Bulwark Tower Shield", "icon": "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 5.png", "stat": "def", "base_val": 6, "block": 0.20, "desc": "Fortress wall of tempered iron and brass."},

	# HELMETS (Slot 5)
	{"slot": ItemData.ItemType.HELMET, "name": "Bronze Barbute", "icon": "res://src/Assets/INVENTORY ICONS/HELMETS/HELMET 1.png", "stat": "def", "base_val": 2, "hp": 15.0, "desc": "Sturdy open-faced helm with cheek guards."},
	{"slot": ItemData.ItemType.HELMET, "name": "Horned Warhelm", "icon": "res://src/Assets/INVENTORY ICONS/HELMETS/HELMET 3.png", "stat": "att", "base_val": 2, "hp": 22.0, "desc": "Intimidating berserker helm etched with war runes."},
	{"slot": ItemData.ItemType.HELMET, "name": "Crusader Greathelm", "icon": "res://src/Assets/INVENTORY ICONS/HELMETS/HELMET 5.png", "stat": "def", "base_val": 4, "hp": 30.0, "desc": "Full plate greathelm built to shrug off lethal strikes."},

	# CHEST ARMOR (Slot 1)
	{"slot": ItemData.ItemType.ARMOR, "name": "Studded Brigandine", "icon": "res://src/Assets/INVENTORY ICONS/ARMORS/ARMOR 1.png", "stat": "def", "base_val": 3, "hp": 25.0, "desc": "Riveted steel plates beneath cured leather."},
	{"slot": ItemData.ItemType.ARMOR, "name": "Scale Hauberk", "icon": "res://src/Assets/INVENTORY ICONS/ARMORS/ARMOR 3.png", "stat": "def", "base_val": 5, "hp": 38.0, "desc": "Interlocking iron scales offering balanced mobility and ward."},
	{"slot": ItemData.ItemType.ARMOR, "name": "Sovereign Plate Cuirass", "icon": "res://src/Assets/INVENTORY ICONS/ARMORS/ARMOR 4.png", "stat": "def", "base_val": 7, "hp": 55.0, "desc": "Masterwork fluted breastplate worn by realm champions."},

	# BOOTS (Slot 2)
	{"slot": ItemData.ItemType.SHOES, "name": " Scout Leather Striders", "icon": "res://src/Assets/INVENTORY ICONS/FOOTWEARS/FOOTWEAR 1.png", "stat": "spd", "base_val": 2, "desc": "Supple boots built for quick footwork."},
	{"slot": ItemData.ItemType.SHOES, "name": "Ironshod Greaves", "icon": "res://src/Assets/INVENTORY ICONS/FOOTWEARS/FOOTWEAR 3.png", "stat": "spd", "base_val": 2, "hp": 18.0, "desc": "Plated greaves that anchor a warrior's stance."},
	{"slot": ItemData.ItemType.SHOES, "name": "Winged Sabatons", "icon": "res://src/Assets/INVENTORY ICONS/FOOTWEARS/FOOTWEAR 5.png", "stat": "spd", "base_val": 4, "hp": 24.0, "desc": "Enchanted warboots carrying their wearer across battlelines."},

	# RINGS (Slot 7)
	{"slot": ItemData.ItemType.RING, "name": "Copper Signet", "icon": "res://src/Assets/INVENTORY ICONS/RINGS/RING 1.png", "stat": "att", "base_val": 2, "crit": 0.02, "desc": "Worn signet ring thrumming with martial vigor."},
	{"slot": ItemData.ItemType.RING, "name": "Emerald Bloodband", "icon": "res://src/Assets/INVENTORY ICONS/RINGS/RING 3.png", "stat": "vit", "base_val": 3, "hp": 20.0, "desc": "Verdant ring that mends flesh amidst combat."},
	{"slot": ItemData.ItemType.RING, "name": "Astral Ruby Loop", "icon": "res://src/Assets/INVENTORY ICONS/RINGS/RING 5.png", "stat": "att", "base_val": 4, "crit": 0.05, "desc": "Faceted ruby band radiating fierce power."},

	# TALISMAN / SCROLL (Slot 3)
	{"slot": ItemData.ItemType.SCROLL, "name": "Oathskin Parchment", "icon": "res://src/Assets/INVENTORY ICONS/SCROLLS/SCROLL 2.png", "stat": "wis", "base_val": 3, "desc": "Inscribed battle litany that sharpens focus and stamina recovery."},
	{"slot": ItemData.ItemType.SCROLL, "name": "Warlord's Writ", "icon": "res://src/Assets/INVENTORY ICONS/SCROLLS/SCROLL 4.png", "stat": "dex", "base_val": 3, "crit": 0.03, "desc": "Ancient combat treatise granting relentless strike tempo."},

	# TRINKET / ARTIFACT (Slot 4)
	{"slot": ItemData.ItemType.ARTIFACT, "name": "Heartstone Relic", "icon": "res://src/Assets/INVENTORY ICONS/STONES/STONE 2.png", "stat": "vit", "base_val": 4, "hp": 35.0, "desc": "Warm amber core pulsing like a second heart."},
	{"slot": ItemData.ItemType.ARTIFACT, "name": "Stormcore Shard", "icon": "res://src/Assets/INVENTORY ICONS/STONES/STONE 4.png", "stat": "dex", "base_val": 4, "crit": 0.05, "desc": "Crackling soulstone recovered from fallen guardians."}
]

const PREFIXES := [
	{"name": "Sturdy", "stats": {"def": 2, "max_hp": 18.0}},
	{"name": "Fierce", "stats": {"att": 3}, "melee": 4.0},
	{"name": "Savage", "stats": {"att": 2, "dex": 2}, "crit": 0.03},
	{"name": "Vanguard's", "stats": {"def": 3, "vit": 2}, "block": 0.05},
	{"name": "Swift", "stats": {"spd": 2, "dex": 2}},
	{"name": "Bloodforged", "stats": {"att": 3, "max_hp": 24.0}, "melee": 5.0},
	{"name": "Runed", "stats": {"wis": 3, "max_mp": 20.0}},
	{"name": "Colossal", "stats": {"max_hp": 36.0, "def": 2}}
]

const SUFFIXES := [
	{"name": "of the Bear", "stats": {"max_hp": 25.0, "vit": 3}},
	{"name": "of the Tiger", "stats": {"att": 3, "dex": 2}, "crit": 0.03},
	{"name": "of the Falcon", "stats": {"spd": 3, "dex": 2}},
	{"name": "of the Wolf", "stats": {"att": 2, "vit": 2, "max_mp": 15.0}},
	{"name": "of the Titan", "stats": {"def": 3, "max_hp": 35.0}, "block": 0.04},
	{"name": "of Valor", "stats": {"att": 2, "def": 2, "wis": 2}},
	{"name": "of Slaughter", "stats": {"att": 4}, "crit": 0.04, "melee": 4.0}
]

static func roll_rarity(source_tier: int = 0, rng: RandomNumberGenerator = null) -> int:
	# source_tier: 0 = normal enemy/chest, 1 = elite, 2 = boss
	var r = rng.randf() if rng else randf()
	match source_tier:
		2: # Boss: Guaranteed Rare+, good shot at Epic/Legendary
			if r < 0.22: return ItemData.Rarity.LEGENDARY
			elif r < 0.62: return ItemData.Rarity.EPIC
			else: return ItemData.Rarity.RARE
		1: # Elite: Uncommon+, decent Rare/Epic
			if r < 0.06: return ItemData.Rarity.LEGENDARY
			elif r < 0.24: return ItemData.Rarity.EPIC
			elif r < 0.62: return ItemData.Rarity.RARE
			else: return ItemData.Rarity.UNCOMMON
		_: # Normal
			if r < 0.01: return ItemData.Rarity.LEGENDARY
			elif r < 0.06: return ItemData.Rarity.EPIC
			elif r < 0.22: return ItemData.Rarity.RARE
			elif r < 0.55: return ItemData.Rarity.UNCOMMON
			else: return ItemData.Rarity.COMMON

static func generate_item(item_level: int = 1, source_tier: int = 0, forced_rarity: int = -1, forced_slot: int = -1) -> ItemData:
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var rarity: int = forced_rarity if forced_rarity >= 0 else roll_rarity(source_tier, rng)
	var candidates: Array = []
	for t in BASE_TEMPLATES:
		if forced_slot == -1 or int(t["slot"]) == forced_slot:
			candidates.append(t)
	if candidates.is_empty():
		candidates = BASE_TEMPLATES.duplicate()

	var tmpl: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
	var lvl: int = max(1, item_level)
	var rarity_mult: float = 1.0 + float(rarity) * 0.35
	var lvl_mult: float = 1.0 + float(lvl - 1) * 0.18
	var scale_mult: float = rarity_mult * lvl_mult

	var item := ItemData.new()
	item.type = tmpl["slot"]
	item.rarity = rarity as ItemData.Rarity
	item.item_level = lvl
	item.max_stack = 1
	item.has_rolled = true
	item.icon_path = str(tmpl["icon"])
	if ResourceLoader.exists(item.icon_path):
		item.icon = load(item.icon_path)

	item.stats = {
		"max_hp": 0.0, "max_mp": 0.0,
		"att": 0, "def": 0, "spd": 0, "dex": 0, "vit": 0, "wis": 0
	}

	# Base stats from template
	var base_name: String = str(tmpl["name"]).strip_edges()
	var main_stat: String = str(tmpl.get("stat", "att"))
	var main_val: int = max(1, int(round(float(tmpl.get("base_val", 2)) * scale_mult)))
	item.stats[main_stat] = int(item.stats.get(main_stat, 0)) + main_val

	if tmpl.has("hp"):
		item.stats["max_hp"] += round(float(tmpl["hp"]) * scale_mult)
	if tmpl.has("melee"):
		item.base_melee_damage += round(float(tmpl["melee"]) * scale_mult * rng.randf_range(0.92, 1.10))
	if tmpl.has("crit"):
		item.crit_bonus += float(tmpl["crit"]) * (1.0 + float(rarity) * 0.25)
	if tmpl.has("block"):
		item.block_bonus += min(0.35, float(tmpl["block"]) * (1.0 + float(rarity) * 0.18))

	# Roll Prefix (Uncommon+ 65%, Rare+ guaranteed)
	var use_prefix: bool = (rarity >= ItemData.Rarity.RARE) or (rarity == ItemData.Rarity.UNCOMMON and rng.randf() < 0.65)
	# Roll Suffix (Uncommon+ 55%, Rare+ 80%, Epic+ guaranteed)
	var use_suffix: bool = (rarity >= ItemData.Rarity.EPIC) or (rarity == ItemData.Rarity.RARE and rng.randf() < 0.80) or (rarity == ItemData.Rarity.UNCOMMON and rng.randf() < 0.55)

	var final_name := base_name
	if use_prefix:
		var pre: Dictionary = PREFIXES[rng.randi_range(0, PREFIXES.size() - 1)]
		final_name = str(pre["name"]) + " " + final_name
		_apply_affix(item, pre, scale_mult * 0.75)

	if use_suffix:
		var suf: Dictionary = SUFFIXES[rng.randi_range(0, SUFFIXES.size() - 1)]
		final_name = final_name + " " + str(suf["name"])
		_apply_affix(item, suf, scale_mult * 0.75)

	if rarity == ItemData.Rarity.LEGENDARY:
		# Legendary bonus empowerment
		item.stats["att"] += max(2, int(round(2.0 * lvl_mult)))
		item.stats["max_hp"] += round(25.0 * lvl_mult)
		item.crit_bonus += 0.03

	item.name = final_name
	item.id = "proc_%s_%d_%d" % [base_name.to_lower().replace(" ", "_"), lvl, rng.randi() % 100000]
	item.description = "Lv.%d %s · %s" % [lvl, ItemData.get_slot_type_name(item.type), str(tmpl.get("desc", ""))]
	item.sell_value = int(round((12.0 + float(lvl) * 6.0) * pow(1.85, float(rarity))))
	return item

static func _apply_affix(item: ItemData, affix: Dictionary, mult: float) -> void:
	var st: Dictionary = affix.get("stats", {})
	for k in st.keys():
		if k == "max_hp" or k == "max_mp":
			item.stats[k] = float(item.stats.get(k, 0.0)) + round(float(st[k]) * mult)
		else:
			item.stats[k] = int(item.stats.get(k, 0)) + max(1, int(round(float(st[k]) * mult * 0.65)))
	if affix.has("melee") and item.type == ItemData.ItemType.WEAPON:
		item.base_melee_damage += round(float(affix["melee"]) * mult)
	if affix.has("crit"):
		item.crit_bonus += float(affix["crit"])
	if affix.has("block") and item.type == ItemData.ItemType.OFFHAND:
		item.block_bonus += float(affix["block"])
