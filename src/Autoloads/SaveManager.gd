extends Node
## SaveManager — Per-character persistence autoload.
## Saves: level, exp, exp_required, gold, max_hp, base_melee_damage, base_ranged_damage
## Each character type has its own independent save slot.

const SAVE_PATH := "user://save.json"

## TestHeroes puts its own file here. It must not be named in this script: the save system loads first,
## and would drag the whole game in with it in the wrong order.
var path := SAVE_PATH

# The fields we persist from player
const SAVED_FIELDS := [
	"level", "exp", "exp_required", "gold",
	"base_max_hp", "base_max_mp",
	"initial_base_melee_damage", "initial_base_ranged_damage",
	"base_att", "base_def", "base_spd", "base_agility", "base_vit", "base_spirit"
]

## Returns a Dictionary with all saves, keyed by character name.
func _load_all() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("SaveManager: could not open save file for reading.")
		return {}
	var text = file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if parsed == null or not (parsed is Dictionary):
		push_warning("SaveManager: save file is corrupt, starting fresh.")
		return {}
	return parsed

func _write_all(data: Dictionary) -> void:
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: could not open save file for writing!")
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

## Returns the saved data for a specific character, or null if none.
func load_character(char_name: String) -> Dictionary:
	var all = _load_all()
	if all.has(char_name):
		return all[char_name]
	return {}

## Saves a player node's progression data under char_name.
func save_character(char_name: String, player: Node) -> void:
	var all = _load_all()
	all[char_name] = pack(player)
	_write_all(all)
	print("SaveManager: saved [%s] — lvl %d, gold %d" % [char_name, int(player.get("level")), int(player.get("gold"))])

## Saves something that is not a hero, e.g. the camp.
func save_slot(slot_name: String, data: Dictionary) -> void:
	var all = _load_all()
	all[slot_name] = data
	_write_all(all)

## Everything about the hero that lasts, as plain data.
func pack(player: Node) -> Dictionary:
	var slot := {}
	for field in SAVED_FIELDS:
		if field in player:
			slot[field] = player.get(field)
			
	# Save inventory if present
	if "inventory" in player and player.inventory and player.inventory.has_method("serialize_inventory"):
		slot["inventory"] = player.inventory.serialize_inventory()
	# Save talents if present
	if "talents" in player and player.talents and player.talents.has_method("serialize_talents"):
		slot["talents"] = player.talents.serialize_talents()
	return slot

## Applies saved data onto a freshly instantiated player node.
func apply_save(char_name: String, player: Node) -> void:
	var slot = load_character(char_name)
	if slot.is_empty():
		print("SaveManager: no save found for [%s], starting fresh." % char_name)
		return
	unpack(slot, player)
	print("SaveManager: loaded [%s] — lvl %d, gold %d" % [char_name, int(player.get("level")), int(player.get("gold"))])

func unpack(slot: Dictionary, player: Node) -> void:
	for field in SAVED_FIELDS:
		if slot.has(field) and field in player:
			player.set(field, slot[field])
			
	# Base stats come from the level, not the save, so balance changes reach old heroes too
	if player.has_method("apply_level_growth"):
		player.apply_level_growth()

	# Load inventory if present in slot and player
	if slot.has("inventory") and "inventory" in player and player.inventory and player.inventory.has_method("deserialize_inventory"):
		player.inventory.deserialize_inventory(slot["inventory"])
	# Load talents (or sync unspent points for legacy saves based on character level!)
	if "talents" in player and player.talents:
		var saved_lvl = int(player.get("level")) if "level" in player else 1
		if slot.has("talents") and slot["talents"] is Dictionary and player.talents.has_method("deserialize_talents"):
			player.talents.deserialize_talents(slot["talents"], saved_lvl)
		elif player.talents.has_method("sync_level"):
			player.talents.sync_level(saved_lvl)
			
	# Recalculate player stats immediately so full stats are processed and signals emitted!
	if player.has_method("recalculate_stats"):
		player.recalculate_stats()
			
	# Clamp hp to saved max_hp
	if "hp" in player and "max_hp" in player:
		player.set("hp", player.get("max_hp"))
	if "stamina" in player and "max_stamina" in player:
		player.set("stamina", player.get("max_stamina"))

func erase_all() -> void:
	_write_all({})

## Deletes saved data for a character (called on death).
func clear_character(char_name: String) -> void:
	var all = _load_all()
	if all.has(char_name):
		all.erase(char_name)
		_write_all(all)
	print("SaveManager: cleared save for [%s]" % char_name)
