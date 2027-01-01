extends RefCounted
class_name Attributes
## Who gets what out of which stat. The idea is as old as Dungeons & Dragons, where fighters live by strength,
## thieves by dexterity and magic-users by intelligence; World of Warcraft tied the same three to kinds of armor:
## strength on plate, agility on leather, intellect on cloth. Here the weight of a job's armor says what he lives by.
##
## Strength, dexterity, intellect: damage. His own counts in full, the other two for a quarter.
## Agility (attack speed), spirit (how fast his bar comes back) and vitality (healing) work for everybody, but
## agility is found mainly on medium gear and spirit on light gear.
## He may wear anything that is not too heavy for him, however little it does for him.

const MAIN := ["intellect", "dexterity", "strength"] # By the weight of his armor (ArmorWeight)
const OTHERS := 0.25
const WORTH := 0.65 # Damage per point, before the weapon's own factor
const LABELS := {"strength": "Strength", "dexterity": "Dexterity", "intellect": "Intellect", "agility": "Agility", "spirit": "Spirit",
	"vit": "Vitality", "def": "Armor", "spd": "Speed", "max_hp": "Health", "max_mp": "Stamina"}
const ALL := ["max_hp", "max_mp", "strength", "dexterity", "intellect", "agility", "spirit", "vit", "def", "spd"] # What gear can carry

static func main_of(job := Job.now()) -> String:
	return MAIN[Job.armor(job)]

## Damage stat of another trade: it does him little good.
static func is_weak(stat: String, job := Job.now()) -> bool:
	return stat in MAIN and stat != main_of(job)

## What the damage stats of his gear are worth to him, as points of his own one.
static func attack(gear: Dictionary, job := Job.now()) -> float:
	var sum := 0.0
	for stat: String in MAIN:
		sum += float(gear.get(stat, 0.0)) * (1.0 if stat == main_of(job) else OTHERS)
	return sum

static func empty() -> Dictionary:
	var stats := {}
	for stat: String in ALL:
		stats[stat] = 0.0 if stat.begins_with("max_") else 0
	return stats

## Gear from before there were strength, dexterity and intellect: its attack becomes what the weapon, or whoever
## wears it, lives by. What was called dexterity is agility now, and wisdom is spirit.
static func bring_up_to_date(item: ItemData) -> void:
	if not (item.stats.has("att") or item.stats.has("dex") or item.stats.has("wis")):
		return
	var old := item.stats
	item.stats = empty()
	for stat: String in old:
		var now: String = {"att": main_of_item(item), "dex": "agility", "wis": "spirit"}.get(stat, stat)
		if item.stats.has(now):
			item.stats[now] += old[stat]

## The damage stat an item is made for.
static func main_of_item(item: ItemData) -> String:
	var stat := str(ItemGenerator.template_of(item).get("stat", ""))
	if item.type == ItemData.ItemType.WEAPON:
		return stat if stat in MAIN else "strength"
	return MAIN[ArmorWeight.of(item)] if ArmorWeight.of(item) >= 0 else main_of()
