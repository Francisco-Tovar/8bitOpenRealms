extends RefCounted
class_name TestHeroes
## FOR TESTING ONLY, offered on the start screen while Job.test_all_jobs is on: every job at the level
## that brings the last talent point, with gear, gold and embers. Kept in files of its own, so the real
## heroes, camp and run are never touched.

const SAVE := "user://test_save.json"
const RUN := "user://test_run.dat"
const LEVEL := TalentComponent.LAST_POINT_LEVEL
const RARITY := ItemData.Rarity.EPIC
const GOLD := 50000
const EMBERS := 1000 # More than the whole camp costs

static var on := false

static func start() -> void:
	_switch(true)
	stock()

static func stop() -> void:
	if on:
		_switch(false)

static func _switch(to: bool) -> void:
	on = to
	SaveManager.path = SAVE if to else SaveManager.SAVE_PATH
	WorldManager.run_path = RUN if to else WorldManager.RUN_PATH
	Camp.forget()
	Stash.forget()
	StatBus.selected_character = Camp.job()

## Wakes everyone who is missing: all of them the first time, later the one who fell.
static func stock() -> void:
	if not on:
		return
	if SaveManager.load_character(Camp.SLOT).is_empty():
		Camp.bring_home(EMBERS)
	for job: String in Job.ALL:
		if SaveManager.load_character(job).is_empty():
			SaveManager.save_slot(job, _hero(job))
	# One of every power in the coffer, to try them
	var tab: Array = Stash.tabs()[0]
	for id: String in Power.BOOK:
		if tab.any(func(cell: Dictionary) -> bool: return cell["item"] != null and cell["item"].power == id):
			continue
		for cell: Dictionary in tab:
			if cell["item"] == null:
				var type: int = Power.BOOK[id]["on"]
				cell["item"] = ItemGenerator.generate_item(LEVEL, 0, RARITY, type, ItemGenerator.strongest(type), Job.now(), id)
				cell["count"] = 1
				break
	Stash.save()

static func _hero(job: String) -> Dictionary:
	var bags := InventoryComponent.new()
	var weapons := _weapons(job)
	var first: Dictionary = {}
	for tmpl: Dictionary in weapons: # He wears the kind he starts out with, the strongest there is
		if tmpl["kind"] == _kind(Job.of(job)["first_weapon"]):
			first = tmpl
	bags.equipment[0] = _gear(job, ItemData.ItemType.WEAPON, first["name"])
	for type: int in [ItemData.ItemType.ARMOR, ItemData.ItemType.SHOES, ItemData.ItemType.SCROLL, ItemData.ItemType.ARTIFACT, ItemData.ItemType.HELMET, ItemData.ItemType.RING]:
		bags.equipment[InventoryComponent.slot_index_for_type(type)] = _gear(job, type, ItemGenerator.strongest(type, Job.armor(job)))
	if Job.of(job)["shield"]:
		bags.equipment[6] = _gear(job, ItemData.ItemType.OFFHAND, ItemGenerator.strongest(ItemData.ItemType.OFFHAND))
	for potion: String in ["HealthPotion_Small", "StaminaPotion_Small"]:
		var item: ItemData = load("res://src/Items/consumables/%s.tres" % potion)
		for pile in 3:
			bags.add_to_bag(item, item.max_stack)
	for tmpl: Dictionary in weapons: # And one of every other kind he can use, to try them
		if tmpl != first:
			bags.add_to_bag(_gear(job, ItemData.ItemType.WEAPON, tmpl["name"]))
	for weight in Job.armor(job): # And the lighter armor he could wear instead
		for type: int in [ItemData.ItemType.ARMOR, ItemData.ItemType.HELMET, ItemData.ItemType.SHOES]:
			bags.add_to_bag(_gear(job, type, ItemGenerator.strongest(type, weight)))
	var packed := bags.serialize_inventory()
	bags.free()
	return {"level": LEVEL, "exp": 0.0, "gold": GOLD, "inventory": packed,
		"talents": {"book": TalentComponent.BOOK_VERSION, "ranks": {}, "firsts": TalentComponent.FIRSTS.keys()}}

static func _gear(job: String, type: int, base: String) -> ItemData:
	return ItemGenerator.generate_item(LEVEL, 0, RARITY, type, base, job)

## The strongest weapon of each kind this job can use, as {"name", "kind", "melee"}.
static func _weapons(job: String) -> Array[Dictionary]:
	var best := {}
	for tmpl: Dictionary in ItemGenerator.BASE_TEMPLATES:
		if int(tmpl["slot"]) != ItemData.ItemType.WEAPON:
			continue
		var kind := _kind(tmpl["name"])
		if kind in Job.of(job)["weapons"] and (not best.has(kind) or float(tmpl["melee"]) > float(best[kind]["melee"])):
			best[kind] = {"name": tmpl["name"], "kind": kind, "melee": tmpl["melee"]}
	var found: Array[Dictionary] = []
	found.assign(best.values())
	return found

static func _kind(base: String) -> String:
	for tmpl: Dictionary in ItemGenerator.BASE_TEMPLATES:
		if tmpl["name"] == base:
			var like := ItemData.new()
			like.type = tmpl["slot"]
			like.name = base
			like.icon_path = tmpl["icon"]
			return WeaponClass.kind_of(like)
	return ""
