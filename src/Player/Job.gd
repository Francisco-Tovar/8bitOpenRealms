extends RefCounted
class_name Job
## The jobs a hero can take up. He starts as a Warrior; the trainer at the camp teaches the others
## for gold and a LifeGem, and lets him change freely between those he knows. Every job has its own
## level, talents and gear (its own slot in the save file); the purse and the coffer are shared.

const FIRST := "Warrior"
const GEM := "res://src/Items/materials/LifeGem.tres"
const GEM_CHANCE := 0.05       # Per slain boss ...
const GEM_CHANCE_DEEPER := 0.03 # ... and this much more for each one slain before it in the same run
const FIRST_PRICE := 1500
const PRICE_STEP := 1500 # Each further job costs this much more than the one before

const ICONS := "res://src/Assets/INVENTORY ICONS/"
const ALL := {
	"Warrior": {"armor": 2, "escape": "roll", "art": "WARRIOR", "text": "Shield and steel, and never a step back.", "arms": "Any blade or hammer, and a shield",
		"weapons": ["sword", "axe", "dagger", "greatsword", "greataxe", "hammer"], "shield": true, "first_weapon": "Iron Broadsword",
		"hp": 190.0, "mp": 100.0, "att": 15, "def": 3, "spd": 10, "agility": 10, "vit": 12, "spirit": 10, "crit": 0.10,
		"special": {"id": "whirlwind", "name": "Whirlwind", "icon": "AXES/AXE 10", "text": "Spin around twice with your weapon held out, and throw back everything near you."}},
	"Druid": {"armor": 1, "escape": "leap", "art": "DRUID", "text": "Swift on four legs, and deadly from afar.", "arms": "Bow",
		"guard": false,
		"weapons": ["bow"], "shield": false, "first_weapon": "Hunter's Shortbow",
		"hp": 150.0, "mp": 100.0, "att": 11, "def": 1, "spd": 13, "agility": 12, "vit": 10, "spirit": 12, "crit": 0.12,
		"special": {"id": "volley", "name": "Thorn Volley", "icon": "BOWS/BOW 5", "text": "Loose a wide fan of nine thorned arrows that fly on through the foes they hit."}},
	"Assassin": {"armor": 1, "escape": "vanish", "art": "ASSASSIN", "text": "A dagger from the dark, and gone again.", "arms": "Throwing daggers",
		"bar": "Bloodlust", "special_cost": 60.0,
		"guard": false,
		"weapons": ["dagger"], "throws": "dagger", "shield": false, "first_weapon": "Steel Dirk",
		"hp": 130.0, "mp": 100.0, "att": 13, "def": 1, "spd": 14, "agility": 15, "vit": 10, "spirit": 10, "crit": 0.22,
		"special": {"id": "shadowstep", "name": "Shadow Step", "icon": "DAGGERS/DAGGER 7", "text": "Vanish and stab one foe in the back, always critically. Costs bloodlust, built up by your hits."}},
	"Barbarian": {"armor": 2, "escape": "tackle", "art": "BARBARIAN", "text": "The biggest weapons, swung with rage.", "arms": "Swords, axes and hammers",
		"bar": "Rage", "special_cost": 50.0,
		"weapons": ["axe", "sword", "greataxe", "hammer", "greatsword"], "shield": false, "first_weapon": "Iron Maul",
		"hp": 215.0, "mp": 100.0, "att": 14, "def": 2, "spd": 10, "agility": 9, "vit": 15, "spirit": 8, "crit": 0.10,
		"special": {"id": "earthshaker", "name": "Earth Shaker", "icon": "HAMMERS/HAMMER 9", "text": "Smash the ground and throw back all near you. Costs rage, built up by fighting and getting hurt."}},
	"Necromancer": {"armor": 0, "escape": "lich", "art": "NECROMANCER", "text": "Feeds on the living to stay among them.", "arms": "Staff",
		"guard": false,
		"weapons": ["staff"], "shield": false, "first_weapon": "Gnarled Staff", "bolt": Color(0.45, 0.95, 0.5),
		"hp": 180.0, "mp": 120.0, "att": 12, "def": 1, "spd": 9, "agility": 9, "vit": 13, "spirit": 14, "crit": 0.08,
		"special": {"id": "harvest", "name": "Soul Harvest", "icon": "STONES/STONE 5", "text": "Tear at the soul of every foe around you. Each one you hit gives you back some health."}},
	"Sorceress": {"armor": 0, "escape": "blink", "art": "SORCERESS", "text": "Frail, but the dark burns at her word.", "arms": "Staff",
		"guard": false,
		"weapons": ["staff"], "shield": false, "first_weapon": "Gnarled Staff", "bolt": Color(0.86, 0.55, 1.0),
		"hp": 135.0, "mp": 135.0, "att": 15, "def": 0, "spd": 10, "agility": 11, "vit": 9, "spirit": 15, "crit": 0.12,
		"special": {"id": "starburst", "name": "Star Burst", "icon": "MAGIC STAFFS/MAGIC STAFF 4", "text": "Hurl a ring of burning bolts around you, in every direction at the same time."}},
}

## FOR TESTING ONLY: every job is known from the start. Set to false before release.
static var test_all_jobs := true

static func now() -> String:
	return StatBus.selected_character if ALL.has(StatBus.selected_character) else FIRST

static func of(job: String) -> Dictionary:
	return ALL.get(job, ALL[FIRST])

## The last word of his special move, for the narrow slot on the action bar.
static func short_special() -> String:
	return str(of(now())["special"]["name"]).split(" ")[-1]

## What the bar below his health is called. Stamina fills up by itself; the others start empty,
## build up in a fight and fade after it.
static func bar_name(job := now()) -> String:
	return of(job).get("bar", "Stamina")

static func builds_up(job := now()) -> bool:
	return of(job).has("bar")

static func bar_color(job := now()) -> Color:
	return {"Stamina": SoulTheme.STAM_GREEN, "Rage": Color(0.80, 0.36, 0.08), "Bloodlust": Color(0.60, 0.10, 0.34)}[bar_name(job)]

## Whether he can block or parry at all. Those who fight from afar cannot.
static func can_guard(job := now()) -> bool:
	return of(job).get("guard", true)

const ARMOR_TEXT := ["Light only", "Light and medium", "Light, medium and heavy"]

## The heaviest armor he can wear (ArmorWeight); anything lighter is fine, too. It also says which stat he lives by (Attributes).
static func armor(job := now()) -> int:
	return int(of(job)["armor"])

static func art_dir(job: String) -> String:
	return "res://src/Assets/Characters/%s_RETRO/" % of(job)["art"]

## The emblem of one of a job's three specializations (tools/make_emblems.py); the first one stands for the job.
static func emblem(job: String, tab: int = 0) -> Texture2D:
	return load("res://src/Assets/EMBLEMS/%s_%d.png" % [job, tab])

## Weapons and shields are made for certain jobs, and armor can be too heavy for him. Everything else fits
## everyone, whatever its stats are.
static func can_use(job: String, item: ItemData) -> bool:
	if not ALL.has(job):
		return true
	if item.type == ItemData.ItemType.WEAPON:
		return WeaponClass.kind_of(item) in ALL[job]["weapons"]
	if ArmorWeight.of(item) > armor(job):
		return false
	return item.type != ItemData.ItemType.OFFHAND or ALL[job]["shield"]

static func price() -> int:
	return FIRST_PRICE + PRICE_STEP * (Camp.jobs().size() - 1)

static func gem_chance(slain_before: int) -> float:
	return GEM_CHANCE + GEM_CHANCE_DEEPER * slain_before

## Gems in his bag and in the coffer.
static func gems(hero: PlayerBase) -> int:
	return hero.inventory.count_of("life_gem") + Stash.count_of("life_gem")

static func can_learn(job: String, hero: PlayerBase) -> bool:
	return not job in Camp.jobs() and hero.gold >= price() and gems(hero) > 0

static func learn(job: String, hero: PlayerBase) -> bool:
	if not can_learn(job, hero):
		return false
	hero.add_gold(-price())
	if not hero.inventory.take_one("life_gem"):
		Stash.take_one("life_gem")
	Camp.add_job(job)
	SaveManager.save_character(now(), hero)
	return true

## Puts the hero to rest and wakes the one of the other job. The purse goes along.
static func change_to(job: String, hero: PlayerBase) -> void:
	var purse := int(hero.gold)
	hero.gold = 0
	SaveManager.save_character(now(), hero)
	var slot := SaveManager.load_character(job)
	slot["gold"] = int(slot.get("gold", 0)) + purse
	SaveManager.save_slot(job, slot)
	Camp.set_job(job)
	StatBus.selected_character = job
