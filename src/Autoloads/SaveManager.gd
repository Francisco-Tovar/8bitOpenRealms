extends Node
## SaveManager — Per-character persistence autoload.
## Saves: level, exp, exp_required, gold, max_hp, base_melee_damage, base_ranged_damage
## Each character type has its own independent save slot.

const SAVE_PATH := "user://save.json"

# The fields we persist from player
const SAVED_FIELDS := [
	"level", "exp", "exp_required", "gold",
	"max_hp", "base_melee_damage", "base_ranged_damage"
]

## Returns a Dictionary with all saves, keyed by character name.
func _load_all() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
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
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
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
	var slot := {}
	for field in SAVED_FIELDS:
		if field in player:
			slot[field] = player.get(field)
	all[char_name] = slot
	_write_all(all)
	
	var lvl = player.get("level") if "level" in player else 1
	var gld = player.get("gold") if "gold" in player else 0
	print("SaveManager: saved [%s] — lvl %d, gold %d" % [char_name, lvl, gld])

## Applies saved data onto a freshly instantiated player node.
func apply_save(char_name: String, player: Node) -> void:
	var slot = load_character(char_name)
	if slot.is_empty():
		print("SaveManager: no save found for [%s], starting fresh." % char_name)
		return
	for field in SAVED_FIELDS:
		if slot.has(field) and field in player:
			player.set(field, slot[field])
			
	# Clamp hp to saved max_hp
	if "hp" in player and "max_hp" in player:
		player.set("hp", player.get("max_hp"))
	if "stamina" in player and "max_stamina" in player:
		player.set("stamina", player.get("max_stamina"))
		
	var lvl = player.get("level") if "level" in player else 1
	var gld = player.get("gold") if "gold" in player else 0
	print("SaveManager: loaded [%s] — lvl %d, gold %d" % [char_name, lvl, gld])

## Deletes saved data for a character (called on death).
func clear_character(char_name: String) -> void:
	var all = _load_all()
	if all.has(char_name):
		all.erase(char_name)
		_write_all(all)
	print("SaveManager: cleared save for [%s]" % char_name)
