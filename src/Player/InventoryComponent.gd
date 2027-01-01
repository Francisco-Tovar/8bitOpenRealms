extends Node
class_name InventoryComponent

signal inventory_changed

const EQUIP_SIZE: int = 8
const BAG_SIZE: int = 24
const HIDEABLE_SLOTS := [1, 2, 4, 5] # Armor, boots, trinket, helmet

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
	return eq_idx in HIDEABLE_SLOTS and hidden_slots[eq_idx]

func toggle_slot_visibility(eq_idx: int) -> bool:
	_ensure_initialized()
	if not eq_idx in HIDEABLE_SLOTS:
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

func is_two_handing() -> bool:
	return WeaponClass.is_two_handed(equipment[0])

## The shield, unless a two-handed weapon keeps it on his back.
func active_shield() -> ItemData:
	return equipment[6] if equipment[6] and equipment[6].type == ItemData.ItemType.OFFHAND and not is_two_handing() else null

## Wrath and Fury: a one-handed weapon in each hand.
func can_dual_wield() -> bool:
	var hero := get_parent() as PlayerBase
	return hero != null and hero.talents.fx("dual_wield") > 0.0

static func _is_one_handed(item: ItemData) -> bool:
	return item != null and item.type == ItemData.ItemType.WEAPON and not WeaponClass.is_two_handed(item)

func is_dual(worn: Array[ItemData] = equipment) -> bool:
	return _is_one_handed(worn[0]) and _is_one_handed(worn[6]) and can_dual_wield()

func second_weapon() -> ItemData:
	return equipment[6] if is_dual() else null

## Both hands are busy, so he can throw a blow back but not hold a guard.
func only_parries() -> bool:
	return is_two_handing() or is_dual()

func fits(item: ItemData, slot: int) -> bool:
	return slot_index_for_type(item.type) == slot or (slot == 6 and _is_one_handed(item) and _is_one_handed(equipment[0]) and can_dual_wield())

## Where it goes when he just puts it on: a second one-handed weapon into the free hand.
func slot_for(item: ItemData) -> int:
	return 6 if equipment[6] == null and equipment[0] != item and fits(item, 6) else slot_index_for_type(item.type)

## When he forgets how to fight with two weapons.
func stow_second_weapon() -> void:
	if equipment[6] and equipment[6].type == ItemData.ItemType.WEAPON and has_free_slot():
		unequip_item(6)

## Why this item cannot be put on right now, or "" when it can.
func equip_problem(item: ItemData) -> String:
	if ArmorWeight.of(item) > Job.armor():
		return "Too heavy for a %s: %s armor at most" % [Job.now(), str(ArmorWeight.NAMES[Job.armor()]).to_lower()] if Job.armor() > 0 else "Too heavy for a %s: light armor only" % Job.now()
	if not Job.can_use(Job.now(), item):
		return "Not a weapon for a %s" % Job.now() if item.type == ItemData.ItemType.WEAPON else "Only a Warrior carries a shield"
	if item.type == ItemData.ItemType.OFFHAND and is_two_handing():
		return "Your %s needs both hands" % str(WeaponClass.of(equipment[0])["label"]).to_lower()
	if WeaponClass.is_two_handed(item) and equipment[6] and equipment[0] and not has_free_slot():
		return "No bag space for your shield"
	return ""

## What comes off when this item goes on: the item in its slot, and the shield for two-handers.
func items_replaced_by(item: ItemData) -> Array[ItemData]:
	var worn: Array[ItemData] = []
	var slot := slot_for(item)
	if slot >= 0 and equipment[slot]:
		worn.append(equipment[slot])
	if WeaponClass.is_two_handed(item) and equipment[6] and not is_two_handing():
		worn.append(equipment[6])
	return worn

## The equipment as it would be with this item on.
func equipment_with(item: ItemData) -> Array[ItemData]:
	var worn := equipment.duplicate()
	worn[slot_for(item)] = item
	return worn

func equip_item(bag_idx: int, char_class: String) -> bool:
	_ensure_initialized()
	if bag_idx < 0 or bag_idx >= bag.size() or bag[bag_idx]["item"] == null:
		return false
	return equip_item_to_slot(bag_idx, slot_for(bag[bag_idx]["item"]), char_class)

## Two-handed weapons send the shield to the bag. Returns false when there is no room for it.
func _stow_shield() -> bool:
	if not is_two_handing() or equipment[6] == null:
		return true
	for i in bag.size():
		if bag[i]["item"] == null:
			bag[i] = {"item": equipment[6], "count": 1}
			equipment[6] = null
			return true
	return false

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

func has_room_for(item: ItemData) -> bool:
	_ensure_initialized()
	return item != null and bag.any(func(cell: Dictionary) -> bool:
		return cell["item"] == null or (item.max_stack > 1 and item.id != "" and cell["item"].id == item.id and cell["count"] < item.max_stack))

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

func count_of(id: String) -> int:
	var total := 0
	for slot in bag:
		if slot["item"] and slot["item"].id == id:
			total += int(slot["count"])
	return total

func take_one(id: String) -> bool:
	for slot in bag:
		if slot["item"] and slot["item"].id == id:
			slot["count"] -= 1
			if slot["count"] <= 0:
				slot["item"] = null
			inventory_changed.emit()
			return true
	return false

func use_first_consumable(is_health: bool, player) -> bool:
	for i in range(bag.size()):
		var item: ItemData = bag[i]["item"]
		if item and item.type == ItemData.ItemType.CONSUMABLE:
			if is_health and "health_potion" in item.id:
				return use_item(i, player)
			elif not is_health and "stamina_potion" in item.id:
				return use_item(i, player)
	return false

static func sell_price(item: ItemData, count: int) -> int:
	return maxi(5, item.sell_value) * maxi(1, count)

func has_free_slot() -> bool:
	return get_used_bag_count() < bag.size()

## Removes the given bag entries (the same dictionaries that sit in `bag`) and returns their price.
func sell_entries(entries: Array) -> int:
	var earned := 0
	for i in range(bag.size()):
		for entry: Dictionary in entries:
			if is_same(bag[i], entry) and entry["item"]:
				earned += sell_price(entry["item"], int(entry["count"]))
				bag[i] = {"item": null, "count": 0}
				break
	if earned > 0:
		inventory_changed.emit()
	return earned

func get_equipment_stats(worn: Array[ItemData] = equipment) -> Dictionary:
	_ensure_initialized()
	var totals = {
		"base_melee_damage": 0.0, "base_ranged_damage": 0.0,
		"crit_bonus": 0.0, "block_bonus": 0.0
	}
	totals.merge(Attributes.empty())
	
	for slot in worn.size():
		var eq := worn[slot]
		var second := slot == 6 and eq != null and eq.type == ItemData.ItemType.WEAPON
		if slot == 6 and (WeaponClass.is_two_handed(worn[0]) or (second and not is_dual(worn))):
			continue
		if eq and ArmorWeight.of(eq) <= Job.armor(): # Too heavy for him: it does nothing
			for key: String in Attributes.ALL:
				if eq.stats.has(key):
					totals[key] += eq.stats[key]
			totals["base_melee_damage"] += eq.base_melee_damage * (0.5 if second else 1.0)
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
			AudioManager.play("potion")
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
		
	if not fits(item, eq_idx) or equip_problem(item) != "":
		return false
	
	var currently_equipped = equipment[eq_idx]
	equipment[eq_idx] = item
	if currently_equipped:
		bag[bag_idx] = {"item": currently_equipped, "count": 1}
	else:
		bag[bag_idx] = {"item": null, "count": 0}
	_stow_shield()
		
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
		return equip_item_to_slot(bag_idx, eq_idx, StatBus.selected_character if StatBus else "Warrior")
	else:
		bag[bag_idx] = {"item": item, "count": 1}
		equipment[eq_idx] = null
		if eq_idx == 4 and StatBus:
			StatBus.artifact_equipped.emit(false)
		inventory_changed.emit()
		return true

static func pack_item(item: ItemData) -> Dictionary:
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
		"even_stamina": true,
		"base_melee_damage": item.base_melee_damage,
		"base_ranged_damage": item.base_ranged_damage,
		"crit_bonus": item.crit_bonus,
		"block_bonus": item.block_bonus,
		"item_level": item.item_level,
		"power": item.power,
		"sell_value": item.sell_value,
		"visual_scale": item.visual_scale
	}

static func unpack_item(d: Dictionary) -> ItemData:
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
	item.power = str(d.get("power", ""))
	Attributes.bring_up_to_date(item)
	if not d.has("even_stamina") and item.stats.get("max_mp", 0.0) > 0.0: # From when stamina on gear grew with its level
		item.stats["max_mp"] = maxf(1.0, roundf(float(item.stats["max_mp"]) / (1.0 + 0.18 * (item.item_level - 1))))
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
			data["equipment"].append(pack_item(eq))
		else:
			data["equipment"].append(null)
			
	for slot in bag:
		if slot["item"]:
			var entry = pack_item(slot["item"])
			entry["count"] = int(slot["count"])
			data["bag"].append(entry)
		else:
			data["bag"].append({"path": "", "count": 0})
	return data

## What his job can no longer use (Assassins once had swords, and every job wore plate) goes to the bag, for
## a piece that is as good.
func _swap_forbidden() -> void:
	for slot: int in [0] + ArmorWeight.SHARES.keys():
		var old := equipment[slot]
		if old == null or Job.can_use(Job.now(), old) or not has_free_slot():
			continue
		for i in BAG_SIZE:
			if bag[i]["item"] == null:
				bag[i] = {"item": old, "count": 1}
				break
		equipment[slot] = ItemGenerator.generate_item(maxi(1, old.item_level), 0, old.rarity, old.type,
			str(Job.of(Job.now())["first_weapon"]) if slot == 0 else ItemGenerator.strongest(old.type, Job.armor()))
	if equipment[6] and equipment[6].type == ItemData.ItemType.OFFHAND and not Job.can_use(Job.now(), equipment[6]):
		unequip_item(6)

func deserialize_inventory(data: Dictionary):
	_ensure_initialized()
	if not data.has("equipment") or not data.has("bag"): return
	
	for i in range(EQUIP_SIZE):
		equipment[i] = null
	for i in range(min(EQUIP_SIZE, data["equipment"].size())):
		var eq_data = data["equipment"][i]
		if eq_data is Dictionary:
			equipment[i] = unpack_item(eq_data)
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
				var item = unpack_item(slot_data)
				if item:
					bag[i] = {"item": item, "count": count}

	for i in range(EQUIP_SIZE):
		hidden_slots[i] = false
	if data.has("hidden_slots") and data["hidden_slots"] is Array:
		var hs: Array = data["hidden_slots"]
		for i in range(min(EQUIP_SIZE, hs.size())):
			hidden_slots[i] = bool(hs[i])

	_swap_forbidden()
	# Heroes saved before hammers became two-handed. With a full bag the shield stays on, unused.
	_stow_shield()
	inventory_changed.emit()
