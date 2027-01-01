extends RefCounted
class_name Stash
## What lies in the coffer at the camp. Shared by every job, and safe from death.

const SLOT := "Coffer"
const TAB_SIZE := 30
const TAB_PRICES := [250, 750, 2000, 5000, 12000, 25000, 50000] # For the second tab and on

static var _tabs: Array = [] # Tabs of {"item": ItemData, "count": int}

static func tabs() -> Array:
	if _tabs.is_empty():
		for saved: Array in SaveManager.load_character(SLOT).get("tabs", []):
			var tab := _new_tab()
			for i in mini(saved.size(), TAB_SIZE):
				var item: ItemData = InventoryComponent.unpack_item(saved[i]) if saved[i] is Dictionary else null
				if item:
					tab[i] = {"item": item, "count": maxi(1, int(saved[i].get("count", 1)))}
			_tabs.append(tab)
		if _tabs.is_empty():
			_tabs.append(_new_tab())
	return _tabs

static func _new_tab() -> Array:
	var tab := []
	for i in TAB_SIZE:
		tab.append({"item": null, "count": 0})
	return tab

static func save() -> void:
	var packed := []
	for tab: Array in tabs():
		packed.append(tab.map(func(entry: Dictionary) -> Variant:
			if entry["item"] == null:
				return null
			var data := InventoryComponent.pack_item(entry["item"])
			data["count"] = entry["count"]
			return data))
	SaveManager.save_slot(SLOT, {"tabs": packed})

## Reads the save file again, e.g. after it was erased.
static func forget() -> void:
	_tabs = []

## Price of the next tab, or -1 when there are no more.
static func tab_price() -> int:
	return TAB_PRICES[tabs().size() - 1] if tabs().size() <= TAB_PRICES.size() else -1

static func buy_tab(hero: PlayerBase) -> bool:
	var price := tab_price()
	if price < 0 or hero.gold < price:
		return false
	hero.add_gold(-price)
	_tabs.append(_new_tab())
	_keep(hero)
	return true

## Moves a bag entry into the tab; onto a pile of its kind first. False when the tab is full.
static func put(tab: int, bag_idx: int, hero: PlayerBase, at: int = -1) -> bool:
	var from: Dictionary = hero.inventory.bag[bag_idx]
	if from["item"] == null:
		return false
	var to := _place_for(tabs()[tab], from["item"], from["count"], at)
	if to < 0:
		return false
	_tabs[tab][to] = {"item": from["item"], "count": int(from["count"]) + int(_tabs[tab][to]["count"])}
	hero.inventory.bag[bag_idx] = {"item": null, "count": 0}
	hero.inventory.inventory_changed.emit()
	_keep(hero)
	return true

## Moves an entry of the coffer into the bag. False when the bag is full.
static func take(tab: int, idx: int, hero: PlayerBase, at: int = -1) -> bool:
	var from: Dictionary = tabs()[tab][idx]
	if from["item"] == null:
		return false
	var to := _place_for(hero.inventory.bag, from["item"], from["count"], at)
	if to < 0:
		return false
	hero.inventory.bag[to] = {"item": from["item"], "count": int(from["count"]) + int(hero.inventory.bag[to]["count"])}
	_tabs[tab][idx] = {"item": null, "count": 0}
	hero.inventory.inventory_changed.emit()
	_keep(hero)
	return true

static func swap(tab: int, a: int, b: int) -> void:
	var moved: Dictionary = tabs()[tab][a]
	_tabs[tab][a] = _tabs[tab][b]
	_tabs[tab][b] = moved
	save()

static func _place_for(slots: Array, item: ItemData, count: int, wanted: int) -> int:
	if wanted >= 0 and slots[wanted]["item"] == null:
		return wanted
	if item.max_stack > 1 and item.id != "":
		for i in slots.size():
			if slots[i]["item"] and slots[i]["item"].id == item.id and int(slots[i]["count"]) + count <= item.max_stack:
				return i
	for i in slots.size():
		if slots[i]["item"] == null:
			return i
	return -1

## Both sides of a move are written at once, so nothing can be doubled or lost.
static func _keep(hero: PlayerBase) -> void:
	save()
	SaveManager.save_character(Job.now(), hero)

static func count_of(id: String) -> int:
	var total := 0
	for tab: Array in tabs():
		for entry: Dictionary in tab:
			if entry["item"] and entry["item"].id == id:
				total += int(entry["count"])
	return total

static func take_one(id: String) -> bool:
	for tab: Array in tabs():
		for entry: Dictionary in tab:
			if entry["item"] and entry["item"].id == id:
				entry["count"] -= 1
				if entry["count"] <= 0:
					entry["item"] = null
				save()
				return true
	return false
