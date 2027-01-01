extends RefCounted
class_name Camp
## The camp and its fire outlive every hero. Embers brought home feed the fire and pay for the works
## below. Kept in the save file next to the hero, but never erased by his death.

const SLOT := "Camp"
## How big the fire is after so many embers spent on the works below: each of them feeds it. Building
## everything takes 353. Each stage has its look in CampFire.LOOKS.
const STAGES := [
	{"at": 0, "name": "Dying Embers"}, {"at": 5, "name": "Flickering Fire"}, {"at": 40, "name": "Steady Fire"},
	{"at": 110, "name": "Great Fire"}, {"at": 230, "name": "Undying Bonfire"},
]
const WORKS := {
	"hearth": {"name": "Warm Hearth", "icon": "STONES/STONE 2", "costs": [6, 15, 30], "text": ["+6% maximum health", "+12% maximum health", "+18% maximum health"]},
	"kettle": {"name": "Healer's Kettle", "icon": "POTIONS/POTION 1", "costs": [5, 14], "text": ["2 health potions each time you set out", "3 health and 2 stamina potions each time you set out"]},
	"forge": {"name": "Old Forge", "icon": "HAMMERS/HAMMER 1", "costs": [8, 20, 45], "text": ["New heroes start with uncommon gear", "New heroes start with rare gear", "New heroes start with epic gear"]},
	"stall": {"name": "Dealer's Trust", "icon": "RINGS/RING 1", "costs": [8, 20, 40], "text": ["The dealer finds better goods and asks 10% less", "Better still, and 20% less", "His very best, and 30% less"]},
	"stories": {"name": "Fireside Stories", "icon": "SCROLLS/SCROLL 2", "costs": [12, 30, 60], "text": ["New heroes start at level 3", "New heroes start at level 5", "New heroes start at level 8"]},
	"jar": {"name": "Ember Jar", "icon": "STONES/STONE 4", "costs": [10, 30], "text": ["A quarter of your embers comes home even if you die", "Half of your embers comes home even if you die"]},
}

static var _data: Dictionary = {}

static func _load() -> Dictionary:
	if _data.is_empty():
		var saved := SaveManager.load_character(SLOT)
		_data = {"embers": int(saved.get("embers", 0)), "total": int(saved.get("total", 0)), "works": {}, "job": str(saved.get("job", Job.FIRST)), "jobs": [Job.FIRST]}
		for job: String in saved.get("jobs", []):
			if Job.ALL.has(job) and not job in _data["jobs"]:
				_data["jobs"].append(job)
		if not _data["job"] in _data["jobs"] and not (Job.test_all_jobs and Job.ALL.has(_data["job"])):
			_data["job"] = Job.FIRST
		for id: String in saved.get("works", {}):
			if WORKS.has(id):
				_data["works"][id] = clampi(int(saved["works"][id]), 0, WORKS[id]["costs"].size())
	return _data

static func _save() -> void:
	SaveManager.save_slot(SLOT, _data)

## Reads the save file again, e.g. after it was erased.
static func forget() -> void:
	_data = {}

static func embers() -> int:
	return _load()["embers"]

static func total() -> int:
	return _load()["total"]

## Embers the fire has eaten: all that were brought home and are not left in the purse.
static func fed() -> int:
	return total() - embers()

static func bring_home(amount: int) -> void:
	if amount <= 0:
		return
	_load()["embers"] += amount
	_data["total"] += amount
	_save()

static func stage() -> int:
	var found := 0
	for i in STAGES.size():
		if fed() >= STAGES[i]["at"]:
			found = i
	return found

static func rank(work: String) -> int:
	return int(_load()["works"].get(work, 0))

## Price of the next step, or -1 when there is none.
static func price(work: String) -> int:
	var costs: Array = WORKS[work]["costs"]
	return int(costs[rank(work)]) if rank(work) < costs.size() else -1

static func build(work: String) -> bool:
	var cost := price(work)
	if cost < 0 or embers() < cost:
		return false
	_data["embers"] -= cost
	_data["works"][work] = rank(work) + 1
	_save()
	return true

# --- Jobs he has learned -------------------------------------------------------

## All of them while Job.test_all_jobs is on.
static func jobs() -> Array:
	return Job.ALL.keys() if Job.test_all_jobs else learned_jobs()

static func learned_jobs() -> Array:
	return _load()["jobs"]

static func job() -> String:
	return _load()["job"]

static func add_job(learned: String) -> void:
	if not learned in learned_jobs():
		_data["jobs"].append(learned)
		_save()

static func set_job(chosen: String) -> void:
	_load()["job"] = chosen
	_save()

# --- What the works do ---------------------------------------------------------

static func health_bonus() -> float:
	return 0.06 * rank("hearth")

static func starter_rarity() -> int:
	return ItemData.Rarity.COMMON + rank("forge")

static func starter_level() -> int:
	return [1, 3, 5, 8][rank("stories")]

static func dealer_discount() -> float:
	return 0.1 * rank("stall")

static func kept_after_death(carried: int) -> int:
	return int(carried * 0.25 * rank("jar"))

static func fill_flasks(hero: PlayerBase) -> void:
	if rank("kettle") > 0:
		hero.inventory.add_to_bag(load("res://src/Items/consumables/HealthPotion_Small.tres"), 1 + rank("kettle"))
	if rank("kettle") > 1:
		hero.inventory.add_to_bag(load("res://src/Items/consumables/StaminaPotion_Small.tres"), 2)
