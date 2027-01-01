extends RefCounted
class_name ItemGenerator
## Rolls gear as prefix + base + suffix, e.g. "Sturdy Scale Hauberk of the Bear". A prefix always means one
## stat and a suffix the same pair of stats, and each kind of gear only carries the stats that suit it and those who
## wear it: strength on heavy gear, dexterity and agility on medium, intellect and spirit on light (Attributes).
## Every icon_path points to an existing imported texture under res://src/Assets/INVENTORY ICONS/

const BASE_TEMPLATES := [
	# WEAPONS (Slot 0). WeaponClass reads the kind from the name and icon.
	{"slot": ItemData.ItemType.WEAPON, "name": "Steel Dirk", "icon": "res://src/Assets/INVENTORY ICONS/DAGGERS/DAGGER 1.png", "melee": 7.0, "stat": "dexterity", "base_val": 2, "crit": 0.04, "desc": "Quick blade that strikes again before the first cut is felt."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Assassin's Dagger", "icon": "res://src/Assets/INVENTORY ICONS/DAGGERS/DAGGER 7.png", "melee": 10.0, "stat": "dexterity", "base_val": 3, "crit": 0.07, "desc": "Needle point made for finding the gap in the armor."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Bloodthorn Dagger", "icon": "res://src/Assets/INVENTORY ICONS/DAGGERS/DAGGER 4.png", "melee": 14.0, "stat": "dexterity", "base_val": 4, "crit": 0.08, "desc": "The red never comes off, however often he wipes it."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Iron Broadsword", "icon": "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 1.png", "melee": 8.0, "stat": "strength", "base_val": 2, "desc": "Balanced steel blade forged for frontline warriors."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Knight's Longsword", "icon": "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 4.png", "melee": 11.0, "stat": "strength", "base_val": 3, "desc": "Long reach and keen edge favored by veteran vanguards."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Crimson Greatsword", "icon": "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 8.png", "melee": 15.0, "stat": "strength", "base_val": 4, "desc": "Heavy blade that cleaves through ranks."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Battle Cleaver", "icon": "res://src/Assets/INVENTORY ICONS/AXES/AXE 3.png", "melee": 13.0, "stat": "strength", "base_val": 3, "crit": 0.03, "desc": "Brutal bearded axe built for critical strikes."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Executioner Greataxe", "icon": "res://src/Assets/INVENTORY ICONS/AXES/AXE 7.png", "melee": 17.0, "stat": "strength", "base_val": 4, "crit": 0.04, "desc": "Massive double-bit axe that punishes wounded foes."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Siege Warhammer", "icon": "res://src/Assets/INVENTORY ICONS/HAMMERS/HAMMER 5.png", "melee": 18.0, "stat": "strength", "base_val": 3, "desc": "Crushing warhammer that staggers armored targets."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Iron Maul", "icon": "res://src/Assets/INVENTORY ICONS/HAMMERS/HAMMER 2.png", "melee": 14.0, "stat": "strength", "base_val": 2, "desc": "A block of iron on a long haft. Slow to lift, hard to stop."},

	{"slot": ItemData.ItemType.WEAPON, "name": "Hunter's Shortbow", "icon": "res://src/Assets/INVENTORY ICONS/BOWS/BOW 1.png", "melee": 8.0, "stat": "dexterity", "base_val": 2, "desc": "Ash and sinew. It has fed many and buried a few."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Yew Longbow", "icon": "res://src/Assets/INVENTORY ICONS/BOWS/BOW 3.png", "melee": 11.0, "stat": "dexterity", "base_val": 3, "crit": 0.03, "desc": "Cut from a graveyard yew. It remembers."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Thornwood Warbow", "icon": "res://src/Assets/INVENTORY ICONS/BOWS/BOW 5.png", "melee": 15.0, "stat": "dexterity", "base_val": 4, "crit": 0.04, "desc": "The string bites the hand that draws it."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Gnarled Staff", "icon": "res://src/Assets/INVENTORY ICONS/MAGIC STAFFS/MAGIC STAFF 1.png", "melee": 8.0, "stat": "intellect", "base_val": 2, "desc": "Driftwood from a river that no longer runs."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Bonewood Staff", "icon": "res://src/Assets/INVENTORY ICONS/MAGIC STAFFS/MAGIC STAFF 3.png", "melee": 12.0, "stat": "intellect", "base_val": 3, "desc": "Half of it grew. The other half was dug up."},
	{"slot": ItemData.ItemType.WEAPON, "name": "Starcaller Staff", "icon": "res://src/Assets/INVENTORY ICONS/MAGIC STAFFS/MAGIC STAFF 5.png", "melee": 16.0, "stat": "intellect", "base_val": 4, "crit": 0.04, "desc": "It hums when the sky is clear, which is never."},

	# SHIELDS / OFFHAND (Slot 6)
	{"slot": ItemData.ItemType.OFFHAND, "name": "Oak Buckler", "icon": "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 1.png", "stat": "def", "base_val": 2, "block": 0.08, "desc": "Light buckler ideal for swift sword parries."},
	{"slot": ItemData.ItemType.OFFHAND, "name": "Iron Targe", "icon": "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 2.png", "stat": "def", "base_val": 3, "block": 0.10, "desc": "Compact strapped targe built for agile parrying."},
	{"slot": ItemData.ItemType.OFFHAND, "name": "Ironbound Kite Shield", "icon": "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 3.png", "stat": "def", "base_val": 4, "block": 0.14, "desc": "Reinforced kite shield that absorbs heavy blows."},
	{"slot": ItemData.ItemType.OFFHAND, "name": "Bulwark Tower Shield", "icon": "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 5.png", "stat": "def", "base_val": 6, "block": 0.20, "desc": "Fortress wall of tempered iron and brass."},

	# HELMETS (Slot 5). "weight": 0 light, 1 medium, 2 heavy (ArmorWeight). "look": what the hero wears on screen.
	{"slot": ItemData.ItemType.HELMET, "name": "Leather Cowl", "icon": "res://src/Assets/INVENTORY ICONS/HELMETS/HELMET 1.png", "weight": 0, "look": "barbute", "main": 1, "stat": "def", "base_val": 1, "hp": 9.0, "desc": "It keeps the rain off and the face in shadow."},
	{"slot": ItemData.ItemType.HELMET, "name": "Tarnished Circlet", "icon": "res://src/Assets/INVENTORY ICONS/HELMETS/HELMET 9.png", "weight": 0, "look": "circlet", "main": 2, "stat": "def", "base_val": 1, "hp": 16.0, "desc": "Some small king wore it. Nobody remembers of what."},
	{"slot": ItemData.ItemType.HELMET, "name": "Bronze Barbute", "icon": "res://src/Assets/INVENTORY ICONS/HELMETS/HELMET 6.png", "weight": 1, "look": "barbute", "main": 1, "stat": "def", "base_val": 2, "hp": 16.0, "desc": "Sturdy open-faced helm with cheek guards."},
	{"slot": ItemData.ItemType.HELMET, "name": "Horned Warhelm", "icon": "res://src/Assets/INVENTORY ICONS/HELMETS/HELMET 3.png", "weight": 1, "look": "horned", "main": 2, "stat": "def", "base_val": 3, "hp": 25.0, "desc": "Intimidating helm etched with war runes."},
	{"slot": ItemData.ItemType.HELMET, "name": "Riveted Greathelm", "icon": "res://src/Assets/INVENTORY ICONS/HELMETS/HELMET 2.png", "weight": 2, "look": "greathelm", "main": 1, "stat": "def", "base_val": 4, "hp": 25.0, "desc": "A bucket with a slit. It has saved uglier heads than yours."},
	{"slot": ItemData.ItemType.HELMET, "name": "Crusader Greathelm", "icon": "res://src/Assets/INVENTORY ICONS/HELMETS/HELMET 5.png", "weight": 2, "look": "greathelm", "main": 2, "stat": "def", "base_val": 6, "hp": 36.0, "desc": "Full plate greathelm built to shrug off lethal strikes."},

	# CHEST ARMOR (Slot 1)
	{"slot": ItemData.ItemType.ARMOR, "name": "Wanderer's Leathers", "icon": "res://src/Assets/INVENTORY ICONS/ARMORS/ARMOR 2.png", "weight": 0, "look": "leather", "main": 2, "stat": "def", "base_val": 1, "hp": 15.0, "desc": "Soft from years of running away."},
	{"slot": ItemData.ItemType.ARMOR, "name": "Gravewoven Robe", "icon": "res://src/Assets/INVENTORY ICONS/ARMORS/ARMOR 10.png", "weight": 0, "look": "leather", "main": 3, "stat": "def", "base_val": 2, "hp": 26.0, "desc": "Spun from shrouds. It weighs nothing, and stops about as much."},
	{"slot": ItemData.ItemType.ARMOR, "name": "Studded Brigandine", "icon": "res://src/Assets/INVENTORY ICONS/ARMORS/ARMOR 1.png", "weight": 1, "look": "leather", "main": 2, "stat": "def", "base_val": 3, "hp": 26.0, "desc": "Riveted steel plates beneath cured leather."},
	{"slot": ItemData.ItemType.ARMOR, "name": "Scale Hauberk", "icon": "res://src/Assets/INVENTORY ICONS/ARMORS/ARMOR 3.png", "weight": 1, "look": "scale", "main": 3, "stat": "def", "base_val": 5, "hp": 40.0, "desc": "Interlocking iron scales offering balanced mobility and ward."},
	{"slot": ItemData.ItemType.ARMOR, "name": "Battered Half-Plate", "icon": "res://src/Assets/INVENTORY ICONS/ARMORS/ARMOR 7.png", "weight": 2, "look": "plate", "main": 2, "stat": "def", "base_val": 7, "hp": 43.0, "desc": "The half that was left. Heavy all the same."},
	{"slot": ItemData.ItemType.ARMOR, "name": "Sovereign Plate Cuirass", "icon": "res://src/Assets/INVENTORY ICONS/ARMORS/ARMOR 4.png", "weight": 2, "look": "plate", "main": 3, "stat": "def", "base_val": 10, "hp": 62.0, "desc": "Masterwork fluted breastplate worn by realm champions."},

	# BOOTS (Slot 2). "armor": what heavier ones protect
	{"slot": ItemData.ItemType.SHOES, "name": "Scout Leather Striders", "icon": "res://src/Assets/INVENTORY ICONS/FOOTWEARS/FOOTWEAR 1.png", "weight": 0, "look": "leather", "main": 1, "stat": "spd", "base_val": 3, "desc": "Supple boots built for quick footwork."},
	{"slot": ItemData.ItemType.SHOES, "name": "Winged Sabatons", "icon": "res://src/Assets/INVENTORY ICONS/FOOTWEARS/FOOTWEAR 5.png", "weight": 0, "look": "winged", "main": 2, "stat": "spd", "base_val": 4, "mp": 16.0, "desc": "Enchanted boots, light as a held breath."},
	{"slot": ItemData.ItemType.SHOES, "name": "Hobnailed Marchers", "icon": "res://src/Assets/INVENTORY ICONS/FOOTWEARS/FOOTWEAR 4.png", "weight": 1, "look": "leather", "main": 1, "stat": "spd", "base_val": 2, "armor": 1, "mp": 8.0, "desc": "They have walked to three wars, and back from two."},
	{"slot": ItemData.ItemType.SHOES, "name": "Wolfhide Boots", "icon": "res://src/Assets/INVENTORY ICONS/FOOTWEARS/FOOTWEAR 8.png", "weight": 1, "look": "leather", "main": 2, "stat": "spd", "base_val": 3, "armor": 2, "mp": 14.0, "desc": "The wolf was quick. You will be quick enough."},
	{"slot": ItemData.ItemType.SHOES, "name": "Ironshod Greaves", "icon": "res://src/Assets/INVENTORY ICONS/FOOTWEARS/FOOTWEAR 3.png", "weight": 2, "look": "greaves", "main": 1, "stat": "spd", "base_val": 1, "armor": 3, "mp": 12.0, "desc": "Plated greaves that anchor a warrior's stance."},
	{"slot": ItemData.ItemType.SHOES, "name": "Fortress Treads", "icon": "res://src/Assets/INVENTORY ICONS/FOOTWEARS/FOOTWEAR 10.png", "weight": 2, "look": "greaves", "main": 2, "stat": "spd", "base_val": 2, "armor": 4, "mp": 16.0, "desc": "Nothing moves the one who wears them. Including him."},

	# RINGS (Slot 7)
	{"slot": ItemData.ItemType.RING, "name": "Copper Signet", "icon": "res://src/Assets/INVENTORY ICONS/RINGS/RING 1.png", "stat": "main", "base_val": 2, "crit": 0.02, "desc": "Worn signet ring thrumming with martial vigor."},
	{"slot": ItemData.ItemType.RING, "name": "Emerald Bloodband", "icon": "res://src/Assets/INVENTORY ICONS/RINGS/RING 3.png", "stat": "agility", "base_val": 3, "crit": 0.03, "desc": "A green stone that hurries the hand that wears it."},
	{"slot": ItemData.ItemType.RING, "name": "Astral Ruby Loop", "icon": "res://src/Assets/INVENTORY ICONS/RINGS/RING 5.png", "stat": "main", "base_val": 4, "crit": 0.05, "desc": "Faceted ruby band radiating fierce power."},

	# TALISMAN / SCROLL (Slot 3)
	{"slot": ItemData.ItemType.SCROLL, "name": "Oathskin Parchment", "icon": "res://src/Assets/INVENTORY ICONS/SCROLLS/SCROLL 2.png", "stat": "spirit", "base_val": 3, "desc": "Inscribed battle litany that sharpens focus and stamina recovery."},
	{"slot": ItemData.ItemType.SCROLL, "name": "Warlord's Writ", "icon": "res://src/Assets/INVENTORY ICONS/SCROLLS/SCROLL 4.png", "stat": "main", "base_val": 3, "mp": 15.0, "desc": "Orders from a war that ended badly. They still stir the blood."},

	# TRINKET / ARTIFACT (Slot 4)
	{"slot": ItemData.ItemType.ARTIFACT, "name": "Heartstone Relic", "icon": "res://src/Assets/INVENTORY ICONS/STONES/STONE 2.png", "stat": "vit", "base_val": 4, "hp": 35.0, "desc": "Warm amber core pulsing like a second heart."},
	{"slot": ItemData.ItemType.ARTIFACT, "name": "Stormcore Shard", "icon": "res://src/Assets/INVENTORY ICONS/STONES/STONE 4.png", "stat": "spirit", "base_val": 4, "crit": 0.05, "desc": "Crackling soulstone recovered from fallen guardians."}
]

## The stats each kind of gear may carry. Armor keeps him alive, boots move him, weapons and rings do harm; and
## any of it can carry what its wearer lives by.
const SLOT_STATS := {
	ItemData.ItemType.WEAPON: ["strength", "dexterity", "intellect", "agility", "spirit", "crit", "melee"],
	ItemData.ItemType.OFFHAND: ["strength", "def", "max_hp", "vit", "block"],
	ItemData.ItemType.HELMET: ["strength", "dexterity", "intellect", "def", "max_hp", "vit", "spirit"],
	ItemData.ItemType.ARMOR: ["strength", "dexterity", "intellect", "def", "max_hp", "vit"],
	ItemData.ItemType.SHOES: ["strength", "dexterity", "intellect", "spd", "agility", "spirit", "max_mp"],
	ItemData.ItemType.RING: ["strength", "dexterity", "intellect", "agility", "spirit", "crit"],
	ItemData.ItemType.SCROLL: ["strength", "dexterity", "intellect", "agility", "spirit", "max_mp"],
	ItemData.ItemType.ARTIFACT: ["strength", "dexterity", "intellect", "max_hp", "vit", "spirit", "max_mp", "crit"], # Trinkets are the wild card
}

## "for": whose gear it is found on, by the weight of their armor: 0 light, 1 medium, 2 heavy. None: on any.
const PREFIXES := [
	{"name": "Mighty", "for": 2, "stats": {"strength": 5}},
	{"name": "Deft", "for": 1, "stats": {"dexterity": 5}},
	{"name": "Arcane", "for": 0, "stats": {"intellect": 5}},
	{"name": "Swift", "for": 1, "stats": {"agility": 5}},
	{"name": "Runed", "for": 0, "stats": {"spirit": 5}},
	{"name": "Sturdy", "stats": {"def": 4}},
	{"name": "Hearty", "stats": {"max_hp": 32.0}},
	{"name": "Mending", "stats": {"vit": 5}},
	{"name": "Fleet", "stats": {"spd": 3}},
	{"name": "Keen", "stats": {"crit": 0.05}},
	{"name": "Tireless", "stats": {"max_mp": 24.0}},
	{"name": "Heavy", "stats": {"melee": 5.0}},
	{"name": "Guardian's", "stats": {"block": 0.06}},
]

## The animals mean what they meant in World of Warcraft, where they did.
const SUFFIXES := [
	{"name": "of the Bear", "for": 2, "stats": {"strength": 4, "vit": 3}},
	{"name": "of the Tiger", "for": 2, "stats": {"strength": 4, "agility": 3}},
	{"name": "of the Lion", "for": 2, "stats": {"strength": 4, "max_mp": 16.0}},
	{"name": "of the Ram", "for": 2, "stats": {"strength": 4, "crit": 0.03}},
	{"name": "of the Monkey", "for": 1, "stats": {"dexterity": 4, "vit": 3}},
	{"name": "of the Wolf", "for": 1, "stats": {"dexterity": 4, "agility": 3}},
	{"name": "of the Fox", "for": 1, "stats": {"dexterity": 4, "max_mp": 16.0}},
	{"name": "of the Viper", "for": 1, "stats": {"dexterity": 4, "crit": 0.03}},
	{"name": "of the Falcon", "for": 1, "stats": {"spd": 2, "agility": 3}},
	{"name": "of the Eagle", "for": 0, "stats": {"intellect": 4, "vit": 3}},
	{"name": "of the Owl", "for": 0, "stats": {"intellect": 4, "spirit": 3}},
	{"name": "of the Moth", "for": 0, "stats": {"intellect": 4, "max_mp": 16.0}},
	{"name": "of the Raven", "for": 0, "stats": {"intellect": 4, "crit": 0.03}},
	{"name": "of the Whale", "for": 0, "stats": {"max_hp": 26.0, "spirit": 3}},
	{"name": "of the Mammoth", "stats": {"def": 3, "max_hp": 26.0}},
	{"name": "of the Boar", "stats": {"def": 3, "vit": 3}},
	{"name": "of the Ox", "stats": {"max_hp": 26.0, "vit": 3}},
	{"name": "of the Tortoise", "stats": {"def": 3, "block": 0.05}},
	{"name": "of the Stag", "stats": {"spd": 2, "max_mp": 16.0}},
	{"name": "of the Serpent", "stats": {"vit": 3, "crit": 0.03}},
]

const LEGENDARY_MULT := 1.35 # On every stat but the damage of the weapon itself

const FOR_HIS_JOB := 0.8 # The rest is for the coffer, and the other jobs
const OWN_WEIGHT := 0.75 # Of the armor that fits him, this much is the kind his job usually wears
const BOSS_RELIC := 0.4 # Chance that a boss leaves a talisman or a trinket besides
const ODD := 0.1 # And some smith always did it his own way: plate with intellect, a robe with strength

static func roll_rarity(source_tier: int = 0, rng: RandomNumberGenerator = null) -> int:
	# source_tier: 0 = normal enemy/chest, 1 = elite, 2 = boss
	var r = rng.randf() if rng else randf()
	match source_tier:
		2: # Boss: Guaranteed Rare+, good shot at Epic/Legendary
			if r < 0.12: return ItemData.Rarity.LEGENDARY
			elif r < 0.50: return ItemData.Rarity.EPIC
			else: return ItemData.Rarity.RARE
		1: # Elite: Uncommon+, decent Rare/Epic
			if r < 0.02: return ItemData.Rarity.LEGENDARY
			elif r < 0.12: return ItemData.Rarity.EPIC
			elif r < 0.45: return ItemData.Rarity.RARE
			else: return ItemData.Rarity.UNCOMMON
		_: # Normal
			if r < 0.004: return ItemData.Rarity.LEGENDARY
			elif r < 0.03: return ItemData.Rarity.EPIC
			elif r < 0.14: return ItemData.Rarity.RARE
			elif r < 0.50: return ItemData.Rarity.UNCOMMON
			else: return ItemData.Rarity.COMMON

static func generate_item(item_level: int = 1, source_tier: int = 0, forced_rarity: int = -1, forced_slot: int = -1, forced_name: String = "", job := Job.now(), forced_power: String = "") -> ItemData:
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var rarity: int = forced_rarity if forced_rarity >= 0 else roll_rarity(source_tier, rng)
	var candidates: Array = []
	for t in BASE_TEMPLATES:
		if (forced_slot == -1 or int(t["slot"]) == forced_slot) and (forced_name == "" or t["name"] == forced_name):
			candidates.append(t)
	if candidates.is_empty():
		candidates = BASE_TEMPLATES.duplicate()
	# Whom it is for, as the weight of their armor
	var wearer := Job.armor(job)
	var for_him := forced_name == "" and rng.randf() < FOR_HIS_JOB
	if for_him:
		var useful := candidates.filter(_is_for_his_job.bind(job))
		if not useful.is_empty():
			candidates = useful

	var tmpl: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
	if for_him and tmpl.has("weight") and rng.randf() < OWN_WEIGHT:
		var usual := candidates.filter(func(t: Dictionary) -> bool: return t["slot"] == tmpl["slot"] and t["weight"] == wearer)
		tmpl = usual[rng.randi() % usual.size()]
	elif forced_name == "" and not for_him:
		wearer = rng.randi() % 3
	if tmpl.has("weight"):
		wearer = int(tmpl["weight"])
	elif tmpl["slot"] == ItemData.ItemType.WEAPON:
		wearer = Attributes.MAIN.find(tmpl["stat"])
	elif tmpl["slot"] == ItemData.ItemType.OFFHAND:
		wearer = ArmorWeight.HEAVY
	if forced_name == "" and rng.randf() < ODD:
		wearer = rng.randi() % 3
	var lvl: int = max(1, item_level)
	var rarity_mult: float = 1.0 + float(rarity) * 0.35
	var lvl_mult: float = 1.0 + float(lvl - 1) * 0.18
	var scale_mult: float = rarity_mult * lvl_mult
	var bar_mult := sqrt(rarity_mult) # Costs never grow, so stamina grows with rarity only, and gently

	var item := ItemData.new()
	item.type = tmpl["slot"]
	item.rarity = rarity as ItemData.Rarity
	item.item_level = lvl
	item.max_stack = 1
	item.has_rolled = true
	item.icon_path = str(tmpl["icon"])
	if ResourceLoader.exists(item.icon_path):
		item.icon = load(item.icon_path)

	item.stats = Attributes.empty()

	# Base stats from template
	var base_name: String = str(tmpl["name"]).strip_edges()
	var main_stat: String = str(tmpl["stat"]) if tmpl["stat"] != "main" else str(Attributes.MAIN[wearer])
	var main_val: int = max(1, int(round(float(tmpl.get("base_val", 2)) * scale_mult)))
	item.stats[main_stat] = int(item.stats.get(main_stat, 0)) + main_val

	if tmpl.has("main"): # Every piece of armor carries a little of what its wearer lives by
		item.stats[Attributes.MAIN[wearer]] += maxi(1, roundi(float(tmpl["main"]) * scale_mult))
	if tmpl.has("armor"):
		item.stats["def"] += maxi(1, roundi(float(tmpl["armor"]) * scale_mult))
	if tmpl.has("hp"):
		item.stats["max_hp"] += round(float(tmpl["hp"]) * scale_mult)
	if tmpl.has("mp"):
		item.stats["max_mp"] += round(float(tmpl["mp"]) * bar_mult)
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
	item.power = Power.roll(item.type, rarity, rng) if forced_power == "" else forced_power.replace("none", "")
	if item.power != "": # It takes the place of the prefix, in the name and in what it is worth
		final_name = str(Power.BOOK[item.power]["word"]) + " " + final_name
	elif use_prefix:
		var pre: Dictionary = _pick(PREFIXES, item.type, wearer, rng)
		final_name = str(pre["name"]) + " " + final_name
		_apply_affix(item, pre, scale_mult * 0.75, bar_mult * 0.6)

	if use_suffix:
		var suf: Dictionary = _pick(SUFFIXES, item.type, wearer, rng)
		final_name = final_name + " " + str(suf["name"])
		_apply_affix(item, suf, scale_mult * 0.75, bar_mult * 0.6)

	if rarity == ItemData.Rarity.LEGENDARY:
		for stat: String in item.stats:
			item.stats[stat] = roundf(item.stats[stat] * LEGENDARY_MULT) if stat in ["max_hp", "max_mp"] else ceili(item.stats[stat] * LEGENDARY_MULT)
		item.crit_bonus *= LEGENDARY_MULT
		item.block_bonus = minf(0.35, item.block_bonus * LEGENDARY_MULT)

	item.name = final_name
	item.id = "proc_%s_%d_%d" % [base_name.to_lower().replace(" ", "_"), lvl, rng.randi() % 100000]
	item.description = "Lv.%d %s · %s" % [lvl, ArmorWeight.label(item), str(tmpl.get("desc", ""))]
	item.sell_value = int(round((12.0 + float(lvl) * 6.0) * pow(1.85, float(rarity)) * (1.5 if item.power != "" else 1.0)))
	return item

static var _by_name := {}

## What an item was made from, by its name. Empty when it was not made here.
static func template_of(item: ItemData) -> Dictionary:
	if not _by_name.has(item.name):
		_by_name[item.name] = {}
		for tmpl: Dictionary in BASE_TEMPLATES:
			if int(tmpl["slot"]) == item.type and str(tmpl["name"]) in item.name:
				_by_name[item.name] = tmpl
	return _by_name[item.name]

## The name of the best base of one kind, for armor the best of that weight.
static func strongest(type: int, weight := -1) -> String:
	var found := ""
	var best := 0
	for tmpl: Dictionary in BASE_TEMPLATES:
		if int(tmpl["slot"]) == type and int(tmpl["base_val"]) >= best and (weight < 0 or int(tmpl.get("weight", weight)) == weight):
			best = int(tmpl["base_val"])
			found = tmpl["name"]
	return found

static func _is_for_his_job(tmpl: Dictionary, job: String) -> bool:
	var like := ItemData.new()
	like.type = tmpl["slot"]
	like.name = tmpl["name"]
	like.icon_path = tmpl["icon"]
	return Job.can_use(job, like)

static func _pick(affixes: Array, slot: int, wearer: int, rng: RandomNumberGenerator) -> Dictionary:
	var fitting := affixes.filter(func(affix: Dictionary) -> bool:
		return int(affix.get("for", wearer)) == wearer and affix["stats"].keys().all(func(stat: String) -> bool: return stat in SLOT_STATS[slot]))
	return fitting[rng.randi() % fitting.size()]

static func _apply_affix(item: ItemData, affix: Dictionary, mult: float, stamina_mult: float) -> void:
	for stat: String in affix["stats"]:
		var amount := float(affix["stats"][stat])
		match stat:
			"crit": item.crit_bonus += amount
			"block": item.block_bonus += amount
			"melee": item.base_melee_damage += roundf(amount * mult)
			"max_hp": item.stats[stat] += roundf(amount * mult)
			"max_mp": item.stats[stat] += roundf(amount * stamina_mult)
			_: item.stats[stat] += maxi(1, roundi(amount * mult * 0.65))
