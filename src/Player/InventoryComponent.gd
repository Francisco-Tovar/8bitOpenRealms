extends Node
class_name InventoryComponent

signal inventory_changed

# Equipment slots: [0] Weapon, [1] Armor, [2] Shoes, [3] Scroll, [4] Artifact
var equipment: Array[ItemData] = [null, null, null, null, null]

# Bag slots: 8 slots. Each slot is a dictionary: {"item": ItemData, "count": int}
var bag: Array[Dictionary] = []

func _ready():
	for i in range(8):
		bag.append({"item": null, "count": 0})

func equip_item(bag_idx: int, char_class: String) -> bool:
	var slot = bag[bag_idx]
	var item = slot["item"]
	if not item: return false
	
	if not item.can_be_equipped_by(char_class):
		return false
	
	# Determine slot by item type
	var eq_idx = -1
	if item.type == ItemData.ItemType.WEAPON: eq_idx = 0
	elif item.type == ItemData.ItemType.ARMOR: eq_idx = 1
	elif item.type == ItemData.ItemType.SHOES: eq_idx = 2
	elif item.type == ItemData.ItemType.SCROLL: eq_idx = 3
	elif item.type == ItemData.ItemType.ARTIFACT: eq_idx = 4
	
	if eq_idx == -1: return false # Not equippable
	
	var currently_equipped = equipment[eq_idx]
	
	# Swap
	equipment[eq_idx] = item
	if currently_equipped:
		bag[bag_idx] = {"item": currently_equipped, "count": 1}
	else:
		bag[bag_idx] = {"item": null, "count": 0}
		
	inventory_changed.emit()
	return true

func unequip_item(eq_idx: int) -> bool:
	var item = equipment[eq_idx]
	if not item: return false
	
	# Find empty bag slot
	var empty_idx = -1
	for i in range(8):
		if not bag[i]["item"]:
			empty_idx = i
			break
			
	if empty_idx != -1:
		bag[empty_idx] = {"item": item, "count": 1}
		equipment[eq_idx] = null
		inventory_changed.emit()
		return true
		
	return false # Bag full

func add_to_bag(item: ItemData, count: int = 1) -> bool:
	# Try stack first
	if item.max_stack > 1:
		for i in range(8):
			if bag[i]["item"] and bag[i]["item"].id == item.id:
				if bag[i]["count"] + count <= item.max_stack:
					bag[i]["count"] += count
					inventory_changed.emit()
					return true
					
	# Try empty slot
	for i in range(8):
		if not bag[i]["item"]:
			bag[i] = {"item": item, "count": count}
			inventory_changed.emit()
			return true
			
	return false # Bag full

func get_equipment_stats() -> Dictionary:
	var totals = {
		"max_hp": 0.0, "max_mp": 0.0,
		"att": 0, "def": 0, "spd": 0, "dex": 0, "vit": 0, "wis": 0,
		"base_melee_damage": 0.0, "base_ranged_damage": 0.0
	}
	
	for eq in equipment:
		if eq:
			for key in totals.keys():
				if eq.stats.has(key):
					totals[key] += eq.stats[key]
			totals["base_melee_damage"] += eq.base_melee_damage
			totals["base_ranged_damage"] += eq.base_ranged_damage
			
	return totals

func clear_bag():
	for i in range(8):
		bag[i] = {"item": null, "count": 0}
	inventory_changed.emit()

func use_item(bag_idx: int, player) -> bool:
	var slot = bag[bag_idx]
	var item = slot["item"]
	if not item or item.type != ItemData.ItemType.CONSUMABLE: return false
	
	var used = false
	# Handle both new 'health_potion_small' and legacy 'health_potion' ids
	if item.id == "health_potion_small" or item.id == "health_potion":
		if player.hp < player.max_hp:
			player.heal(10.0)
			used = true
	elif item.id == "health_potion_large":
		if player.hp < player.max_hp:
			player.heal(25.0)
			used = true
	elif item.id == "stamina_potion_small":
		if player.mp < player.max_mp:
			player.restore_stamina(20.0)
			used = true
	elif item.id == "stamina_potion_large":
		if player.mp < player.max_mp:
			player.restore_stamina(50.0)
			used = true
			
	if used:
		slot["count"] -= 1
		if slot["count"] <= 0:
			slot["item"] = null
		inventory_changed.emit()
		return true
		
	return false

func swap_bag_slots(from_idx: int, to_idx: int):
	var temp = bag[from_idx]
	bag[from_idx] = bag[to_idx]
	bag[to_idx] = temp
	inventory_changed.emit()

func equip_item_to_slot(bag_idx: int, eq_idx: int, char_class: String) -> bool:
	var slot = bag[bag_idx]
	var item = slot["item"]
	if not item: return false
	
	if not item.can_be_equipped_by(char_class):
		return false
		
	if eq_idx == 0 and item.type != ItemData.ItemType.WEAPON: return false
	elif eq_idx == 1 and item.type != ItemData.ItemType.ARMOR: return false
	elif eq_idx == 2 and item.type != ItemData.ItemType.SHOES: return false
	elif eq_idx == 3 and item.type != ItemData.ItemType.SCROLL: return false
	elif eq_idx == 4 and item.type != ItemData.ItemType.ARTIFACT: return false
	
	var currently_equipped = equipment[eq_idx]
	equipment[eq_idx] = item
	if currently_equipped:
		bag[bag_idx] = {"item": currently_equipped, "count": 1}
	else:
		bag[bag_idx] = {"item": null, "count": 0}
		
	inventory_changed.emit()
	return true

func unequip_item_to_slot(eq_idx: int, bag_idx: int) -> bool:
	var item = equipment[eq_idx]
	if not item: return false
	
	var target_slot = bag[bag_idx]
	var target_item = target_slot["item"]
	
	if target_item:
		var correct_type = false
		if eq_idx == 0 and target_item.type == ItemData.ItemType.WEAPON: correct_type = true
		elif eq_idx == 1 and target_item.type == ItemData.ItemType.ARMOR: correct_type = true
		elif eq_idx == 2 and target_item.type == ItemData.ItemType.SHOES: correct_type = true
		elif eq_idx == 3 and target_item.type == ItemData.ItemType.SCROLL: correct_type = true
		elif eq_idx == 4 and target_item.type == ItemData.ItemType.ARTIFACT: correct_type = true
		
		var char_class = StatBus.selected_character if StatBus else "Knight"
		if correct_type and target_item.can_be_equipped_by(char_class):
			equipment[eq_idx] = target_item
			bag[bag_idx] = {"item": item, "count": 1}
			inventory_changed.emit()
			return true
		else:
			return false
	else:
		bag[bag_idx] = {"item": item, "count": 1}
		equipment[eq_idx] = null
		inventory_changed.emit()
		return true

func serialize_inventory() -> Dictionary:
	var data = {
		"equipment": [],
		"bag": []
	}
	
	for eq in equipment:
		if eq:
			var path = eq.resource_path if eq.resource_path != "" else eq.get_meta("base_path", "")
			data["equipment"].append({
				"path": path,
				"has_rolled": eq.has_rolled,
				"stats": eq.stats,
				"base_melee_damage": eq.base_melee_damage,
				"base_ranged_damage": eq.base_ranged_damage
			})
		else:
			data["equipment"].append(null)
			
	for slot in bag:
		if slot["item"]:
			var item = slot["item"]
			var path = item.resource_path if item.resource_path != "" else item.get_meta("base_path", "")
			data["bag"].append({
				"path": path,
				"count": slot["count"],
				"has_rolled": item.has_rolled,
				"stats": item.stats,
				"base_melee_damage": item.base_melee_damage,
				"base_ranged_damage": item.base_ranged_damage
			})
		else:
			data["bag"].append({
				"path": "",
				"count": 0
			})
			
	return data

func deserialize_inventory(data: Dictionary):
	if not data.has("equipment") or not data.has("bag"): return
	
	# Load equipment
	for i in range(min(5, data["equipment"].size())):
		var eq_data = data["equipment"][i]
		if eq_data == null:
			equipment[i] = null
		elif eq_data is Dictionary:
			var path = eq_data.get("path", "")
			if path != "":
				var res = load(path)
				if res is ItemData:
					var rolled = res.duplicate(true)
					rolled.set_meta("base_path", path)
					rolled.has_rolled = eq_data.get("has_rolled", false)
					rolled.stats = eq_data.get("stats", rolled.stats.duplicate())
					rolled.base_melee_damage = eq_data.get("base_melee_damage", rolled.base_melee_damage)
					rolled.base_ranged_damage = eq_data.get("base_ranged_damage", rolled.base_ranged_damage)
					equipment[i] = rolled
				else:
					equipment[i] = null
			else:
				equipment[i] = null
		elif eq_data is String: # old format compatibility
			if eq_data != "":
				var res = load(eq_data)
				if res is ItemData:
					equipment[i] = res
				else:
					equipment[i] = null
			else:
				equipment[i] = null
		else:
			equipment[i] = null
			
	# Load bag
	for i in range(min(8, data["bag"].size())):
		var slot_data = data["bag"][i]
		if slot_data is Dictionary:
			var path = slot_data.get("path", "")
			var count = int(slot_data.get("count", 0))
			if path != "" and count > 0:
				var res = load(path)
				if res is ItemData:
					# Check if it was rolled
					if slot_data.has("has_rolled"):
						var rolled = res.duplicate(true)
						rolled.set_meta("base_path", path)
						rolled.has_rolled = slot_data.get("has_rolled", false)
						rolled.stats = slot_data.get("stats", rolled.stats.duplicate())
						rolled.base_melee_damage = slot_data.get("base_melee_damage", rolled.base_melee_damage)
						rolled.base_ranged_damage = slot_data.get("base_ranged_damage", rolled.base_ranged_damage)
						bag[i] = {"item": rolled, "count": count}
					else:
						# Old format, just load directly
						bag[i] = {"item": res, "count": count}
				else:
					bag[i] = {"item": null, "count": 0}
			else:
				bag[i] = {"item": null, "count": 0}
		else:
			bag[i] = {"item": null, "count": 0}
			
	inventory_changed.emit()
