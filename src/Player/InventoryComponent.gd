extends Node
class_name InventoryComponent

signal inventory_changed

const EQUIP_SIZE: int = 8
const BAG_SIZE: int = 24

# Equipment slots (indices 0..4 preserved for backwards save compatibility):
# [0] Weapon, [1] Chest Armor, [2] Boots, [3] Talisman/Scroll,
# [4] Trinket/Artifact, [5] Helmet, [6] Shield/Offhand, [7] Ring
var equipment: Array[ItemData] = []
var hidden_slots: Array[bool] = []

# Bag slots: 24 slots (6x4 / 8x3). Each slot: {"item": ItemData, "count": int}
var bag: Array[Dictionary] = []

func _init():
	_ensure_initialized()

func _ready():
	_ensure_initialized()

func _ensure_initialized():
	if equipment.size() < EQUIP_SIZE:
		while equipment.size() < EQUIP_SIZE:
			equipment.append(null)
	if hidden_slots.size() < EQUIP_SIZE:
		while hidden_slots.size() < EQUIP_SIZE:
			hidden_slots.append(false)
	if bag.size() < BAG_SIZE:
		while bag.size() < BAG_SIZE:
			bag.append({"item": null, "count": 0})

func is_slot_hidden(eq_idx: int) -> bool:
	_ensure_initialized()
	if eq_idx < 0 or eq_idx >= hidden_slots.size():
		return false
	return hidden_slots[eq_idx]

func toggle_slot_visibility(eq_idx: int) -> bool:
	_ensure_initialized()
	if eq_idx < 0 or eq_idx >= hidden_slots.size():
		return false
	hidden_slots[eq_idx] = not hidden_slots[eq_idx]
	inventory_changed.emit()
	return hidden_slots[eq_idx]

static func slot_index_for_type(item_type: int) -> int:
	match item_type:
		ItemData.ItemType.WEAPON: return 0
		ItemData.ItemType.ARMOR: return 1
		ItemData.ItemType.SHOES: return 2
		ItemData.ItemType.SCROLL: return 3
		ItemData.ItemType.ARTIFACT: return 4
		ItemData.ItemType.HELMET: return 5
		ItemData.ItemType.OFFHAND: return 6
		ItemData.ItemType.RING: return 7
	return -1

func equip_item(bag_idx: int, char_class: String) -> bool:
	_ensure_initialized()
	if bag_idx < 0 or bag_idx >= bag.size(): return false
	var slot = bag[bag_idx]
	var item: ItemData = slot["item"]
	if not item: return false
	
	if not item.can_be_equipped_by(char_class):
		return false
	
	var eq_idx = slot_index_for_type(item.type)
	if eq_idx == -1: return false
	
	var currently_equipped = equipment[eq_idx]
	equipment[eq_idx] = item
	if currently_equipped:
		bag[bag_idx] = {"item": currently_equipped, "count": 1}
	else:
		bag[bag_idx] = {"item": null, "count": 0}
		
	if eq_idx == 4 and StatBus:
		StatBus.artifact_equipped.emit(true)
	inventory_changed.emit()
	return true

func unequip_item(eq_idx: int) -> bool:
	_ensure_initialized()
	if eq_idx < 0 or eq_idx >= equipment.size(): return false
	var item = equipment[eq_idx]
	if not item: return false
	
	var empty_idx = -1
	for i in range(bag.size()):
		if not bag[i]["item"]:
			empty_idx = i
			break
			
	if empty_idx != -1:
		bag[empty_idx] = {"item": item, "count": 1}
		equipment[eq_idx] = null
		if eq_idx == 4 and StatBus:
			StatBus.artifact_equipped.emit(false)
		inventory_changed.emit()
		return true
		
	return false

func add_to_bag(item: ItemData, count: int = 1) -> bool:
	_ensure_initialized()
	if not item: return false
	if item.max_stack > 1:
		for i in range(bag.size()):
			if bag[i]["item"] and bag[i]["item"].id != "" and bag[i]["item"].id == item.id:
				if bag[i]["count"] + count <= item.max_stack:
					bag[i]["count"] += count
					inventory_changed.emit()
					return true
					
	for i in range(bag.size()):
		if not bag[i]["item"]:
			bag[i] = {"item": item, "count": count}
			inventory_changed.emit()
			return true
			
	return false

func get_used_bag_count() -> int:
	var n := 0
	for slot in bag:
		if slot["item"] != null:
			n += 1
	return n

func count_consumables_by_kind(is_health: bool) -> int:
	var total := 0
	for slot in bag:
		var item: ItemData = slot["item"]
		if item and item.type == ItemData.ItemType.CONSUMABLE:
			if is_health and "health_potion" in item.id:
				total += int(slot["count"])
			elif not is_health and "stamina_potion" in item.id:
				total += int(slot["count"])
	return total

func use_first_consumable(is_health: bool, player) -> bool:
	for i in range(bag.size()):
		var item: ItemData = bag[i]["item"]
		if item and item.type == ItemData.ItemType.CONSUMABLE:
			if is_health and "health_potion" in item.id:
				return use_item(i, player)
			elif not is_health and "stamina_potion" in item.id:
				return use_item(i, player)
	return false

func sell_junk_items(max_rarity: int = ItemData.Rarity.COMMON) -> int:
	var gold_earned := 0
	var changed := false
	for i in range(bag.size()):
		var item: ItemData = bag[i]["item"]
		if item and item.type != ItemData.ItemType.CONSUMABLE and item.rarity <= max_rarity:
			var val = max(5, item.sell_value) * max(1, int(bag[i]["count"]))
			gold_earned += val
			bag[i] = {"item": null, "count": 0}
			changed = true
	if changed:
		inventory_changed.emit()
	return gold_earned

func sell_bag_slot(bag_idx: int) -> int:
	if bag_idx < 0 or bag_idx >= bag.size(): return 0
	var item: ItemData = bag[bag_idx]["item"]
	if not item: return 0
	var val = max(5, item.sell_value) * max(1, int(bag[bag_idx]["count"]))
	bag[bag_idx] = {"item": null, "count": 0}
	inventory_changed.emit()
	return val

func get_equipment_stats() -> Dictionary:
	_ensure_initialized()
	var totals = {
		"max_hp": 0.0, "max_mp": 0.0,
		"att": 0, "def": 0, "spd": 0, "dex": 0, "vit": 0, "wis": 0,
		"base_melee_damage": 0.0, "base_ranged_damage": 0.0,
		"crit_bonus": 0.0, "block_bonus": 0.0
	}
	
	for eq in equipment:
		if eq:
			for key in ["max_hp", "max_mp", "att", "def", "spd", "dex", "vit", "wis"]:
				if eq.stats.has(key):
					totals[key] += eq.stats[key]
			totals["base_melee_damage"] += eq.base_melee_damage
			totals["base_ranged_damage"] += eq.base_ranged_damage
			totals["crit_bonus"] += eq.crit_bonus
			totals["block_bonus"] += eq.block_bonus
			
	return totals

func clear_bag():
	_ensure_initialized()
	for i in range(bag.size()):
		bag[i] = {"item": null, "count": 0}
	inventory_changed.emit()

func use_item(bag_idx: int, player) -> bool:
	_ensure_initialized()
	if bag_idx < 0 or bag_idx >= bag.size(): return false
	var slot = bag[bag_idx]
	var item: ItemData = slot["item"]
	if not item or item.type != ItemData.ItemType.CONSUMABLE: return false
	
	var used = false
	# Percentage-scaled + flat floor potion healing so potions stay meaningful at higher levels!
	if item.id == "health_potion_small" or item.id == "health_potion":
		if player.hp < player.max_hp:
			player.heal(max(20.0, player.max_hp * 0.25))
			used = true
	elif item.id == "health_potion_large":
		if player.hp < player.max_hp:
			player.heal(max(45.0, player.max_hp * 0.50))
			used = true
	elif item.id == "stamina_potion_small":
		if player.mp < player.max_mp:
			player.restore_stamina(max(25.0, player.max_mp * 0.30))
			used = true
	elif item.id == "stamina_potion_large":
		if player.mp < player.max_mp:
			player.restore_stamina(max(55.0, player.max_mp * 0.60))
			used = true
			
	if used:
		if AudioManager:
			AudioManager.play_potion()
		slot["count"] -= 1
		if slot["count"] <= 0:
			slot["item"] = null
			slot["count"] = 0
		inventory_changed.emit()
		return true
		
	return false

func swap_bag_slots(from_idx: int, to_idx: int):
	_ensure_initialized()
	if from_idx < 0 or from_idx >= bag.size() or to_idx < 0 or to_idx >= bag.size():
		return
	var temp = bag[from_idx]
	bag[from_idx] = bag[to_idx]
	bag[to_idx] = temp
	inventory_changed.emit()

func equip_item_to_slot(bag_idx: int, eq_idx: int, char_class: String) -> bool:
	_ensure_initialized()
	if bag_idx < 0 or bag_idx >= bag.size() or eq_idx < 0 or eq_idx >= equipment.size():
		return false
	var slot = bag[bag_idx]
	var item: ItemData = slot["item"]
	if not item: return false
	
	if not item.can_be_equipped_by(char_class):
		return false
		
	if slot_index_for_type(item.type) != eq_idx:
		return false
	
	var currently_equipped = equipment[eq_idx]
	equipment[eq_idx] = item
	if currently_equipped:
		bag[bag_idx] = {"item": currently_equipped, "count": 1}
	else:
		bag[bag_idx] = {"item": null, "count": 0}
		
	if eq_idx == 4 and StatBus:
		StatBus.artifact_equipped.emit(true)
	inventory_changed.emit()
	return true

func unequip_item_to_slot(eq_idx: int, bag_idx: int) -> bool:
	_ensure_initialized()
	if eq_idx < 0 or eq_idx >= equipment.size() or bag_idx < 0 or bag_idx >= bag.size():
		return false
	var item = equipment[eq_idx]
	if not item: return false
	
	var target_slot = bag[bag_idx]
	var target_item: ItemData = target_slot["item"]
	
	if target_item:
		var char_class = StatBus.selected_character if StatBus else "Warrior"
		if slot_index_for_type(target_item.type) == eq_idx and target_item.can_be_equipped_by(char_class):
			equipment[eq_idx] = target_item
			bag[bag_idx] = {"item": item, "count": 1}
			inventory_changed.emit()
			return true
		return false
	else:
		bag[bag_idx] = {"item": item, "count": 1}
		equipment[eq_idx] = null
		if eq_idx == 4 and StatBus:
			StatBus.artifact_equipped.emit(false)
		inventory_changed.emit()
		return true

func _serialize_single_item(item: ItemData) -> Dictionary:
	var path = item.resource_path if item.resource_path != "" else str(item.get_meta("base_path", ""))
	var icon_p = item.icon_path
	if icon_p == "" and item.icon and item.icon.resource_path != "":
		icon_p = item.icon.resource_path
	return {
		"path": path,
		"id": item.id,
		"name": item.name,
		"description": item.description,
		"type": int(item.type),
		"rarity": int(item.rarity),
		"icon_path": icon_p,
		"allowed_classes": item.allowed_classes,
		"max_stack": item.max_stack,
		"has_rolled": item.has_rolled,
		"stats": item.stats.duplicate(),
		"base_melee_damage": item.base_melee_damage,
		"base_ranged_damage": item.base_ranged_damage,
		"crit_bonus": item.crit_bonus,
		"block_bonus": item.block_bonus,
		"item_level": item.item_level,
		"sell_value": item.sell_value,
		"visual_scale": item.visual_scale
	}

func _deserialize_single_item(d: Dictionary) -> ItemData:
	var path = str(d.get("path", ""))
	var item: ItemData = null
	if path != "" and ResourceLoader.exists(path):
		var res = load(path)
		if res is ItemData:
			item = res.duplicate(true)
			item.set_meta("base_path", path)
	elif d.get("name", "") != "":
		# Procedurally generated RPG item!
		item = ItemData.new()
		item.id = str(d.get("id", ""))
		item.name = str(d.get("name", "Equipment"))
		item.description = str(d.get("description", ""))
		item.type = int(d.get("type", ItemData.ItemType.WEAPON)) as ItemData.ItemType
		item.rarity = int(d.get("rarity", ItemData.Rarity.COMMON)) as ItemData.Rarity
		item.max_stack = int(d.get("max_stack", 1))
		var icon_p = str(d.get("icon_path", ""))
		item.icon_path = icon_p
		if icon_p != "" and ResourceLoader.exists(icon_p):
			item.icon = load(icon_p)
		if d.has("allowed_classes") and d["allowed_classes"] is Array:
			var cls_arr: Array[String] = []
			for c in d["allowed_classes"]:
				cls_arr.append(str(c))
			item.allowed_classes = cls_arr

	if item == null:
		return null

	if d.has("has_rolled"):
		item.has_rolled = bool(d.get("has_rolled", false))
	if d.has("stats") and d["stats"] is Dictionary:
		item.stats = d["stats"].duplicate()
	if d.has("base_melee_damage"):
		item.base_melee_damage = float(d.get("base_melee_damage", item.base_melee_damage))
	if d.has("base_ranged_damage"):
		item.base_ranged_damage = float(d.get("base_ranged_damage", item.base_ranged_damage))
	if d.has("crit_bonus"):
		item.crit_bonus = float(d.get("crit_bonus", 0.0))
	if d.has("block_bonus"):
		item.block_bonus = float(d.get("block_bonus", 0.0))
	if d.has("item_level"):
		item.item_level = int(d.get("item_level", 1))
	if d.has("sell_value"):
		item.sell_value = int(d.get("sell_value", 10))
	if d.has("visual_scale"):
		item.visual_scale = float(d.get("visual_scale", 1.0))
	return item

func serialize_inventory() -> Dictionary:
	_ensure_initialized()
	var data = {
		"equipment": [],
		"bag": [],
		"hidden_slots": hidden_slots.duplicate()
	}
	for eq in equipment:
		if eq:
			data["equipment"].append(_serialize_single_item(eq))
		else:
			data["equipment"].append(null)
			
	for slot in bag:
		if slot["item"]:
			var entry = _serialize_single_item(slot["item"])
			entry["count"] = int(slot["count"])
			data["bag"].append(entry)
		else:
			data["bag"].append({"path": "", "count": 0})
	return data

func deserialize_inventory(data: Dictionary):
	_ensure_initialized()
	if not data.has("equipment") or not data.has("bag"): return
	
	for i in range(EQUIP_SIZE):
		equipment[i] = null
	for i in range(min(EQUIP_SIZE, data["equipment"].size())):
		var eq_data = data["equipment"][i]
		if eq_data is Dictionary:
			equipment[i] = _deserialize_single_item(eq_data)
		elif eq_data is String and eq_data != "" and ResourceLoader.exists(eq_data):
			var res = load(eq_data)
			equipment[i] = res if res is ItemData else null
			
	for i in range(BAG_SIZE):
		bag[i] = {"item": null, "count": 0}
	for i in range(min(BAG_SIZE, data["bag"].size())):
		var slot_data = data["bag"][i]
		if slot_data is Dictionary:
			var count = int(slot_data.get("count", 0))
			if count > 0:
				var item = _deserialize_single_item(slot_data)
				if item:
					bag[i] = {"item": item, "count": count}

	for i in range(EQUIP_SIZE):
		hidden_slots[i] = false
	if data.has("hidden_slots") and data["hidden_slots"] is Array:
		var hs: Array = data["hidden_slots"]
		for i in range(min(EQUIP_SIZE, hs.size())):
			hidden_slots[i] = bool(hs[i])

	inventory_changed.emit()
