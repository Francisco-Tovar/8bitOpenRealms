extends RefCounted
class_name ActionBar
## Which ability sits on which key. The keys stay where they are; abilities can be swapped
## between them on the HUD. The layout is a setting, so it outlives runs and deaths.

signal changed

const SETTINGS := "user://settings.cfg"
## Input map action and label of each key on the bar, left to right.
const KEYS := [
	{"input": "shoot", "label": "LMB"},
	{"input": "shoot_secondary", "label": "RMB"},
	{"input": "ability", "label": "MMB"},
	{"input": "dodge", "label": "Space"},
	{"input": "potion_1", "label": "1"},
	{"input": "potion_2", "label": "2"},
]
const MOUSE_SLOTS := [0, 1, 2]
const ABILITIES := {
	"attack": {"name": "Attack", "icon": "SWORDS/SWORD 4", "text": "Strike where you aim. Hold to keep swinging."},
	"block": {"name": "Block", "icon": "SHIELDS/SHIELD 3", "text": "Hold to guard the side you look at. Raise it just before a hit to parry."},
	"whirlwind": {"name": "Whirlwind", "icon": "AXES/AXE 10", "text": "Spin and hit everything around you."},
	"roll": {"name": "Roll"}, # Every job has its own (Escape)
	"health": {"name": "Health", "icon": "POTIONS/POTION 1", "text": "Drink a health potion from your bag."},
	"stamina": {"name": "Stamina", "icon": "POTIONS/POTION 3", "text": "Drink a stamina potion from your bag."},
}

## Shown in place of "block" while both hands are on the weapon.
const TWO_HAND_PARRY := {"name": "Parry", "text": "Half a second in which hits from the front are thrown back. Then you are open until you parry again. Your hands are full, so there is no lasting block."}

## What an ability is called, looks like and does for the job he has now. Empty for one he does not have.
static func info(ability: String) -> Dictionary:
	match ability:
		"whirlwind": return Job.of(Job.now())["special"]
		"roll": return Escape.of()
		"block" when not Job.can_guard(): return {}
	return ABILITIES[ability]

var slots: Array[String] = ["attack", "block", "whirlwind", "roll", "health", "stamina"]
var pointer_on_ui: bool = false # Set by the HUD: clicks on the bar are not attacks
var _touched: Dictionary = {} # Abilities whose touch button came down since the last poll
var _swallowed: Dictionary = {} # Slots whose current press was spent on something else

func load_layout() -> void:
	var file := ConfigFile.new()
	if file.load(SETTINGS) != OK:
		return
	var saved: Array = file.get_value("action_bar", "slots", [])
	# Only a complete layout counts, so no ability can go missing
	for ability: String in ABILITIES:
		if saved.count(ability) != 1:
			return
	if saved.size() == slots.size():
		slots.assign(saved)
		changed.emit()

func swap(a: int, b: int) -> void:
	var moved := slots[a]
	slots[a] = slots[b]
	slots[b] = moved
	var file := ConfigFile.new()
	file.load(SETTINGS)
	file.set_value("action_bar", "slots", slots)
	file.save(SETTINGS)
	changed.emit()

func key_of(ability: String) -> String:
	return KEYS[slots.find(ability)]["label"]

## Call once per physics frame, before asking for any ability.
func poll() -> void:
	_touched = TouchControls.take_presses()
	for slot in KEYS.size():
		if not Input.is_action_pressed(KEYS[slot]["input"]):
			_swallowed.erase(slot)
	for slot: int in MOUSE_SLOTS:
		if pointer_on_ui and Input.is_action_just_pressed(KEYS[slot]["input"]):
			_swallowed[slot] = true

## The held left click was spent on the world (an item, the merchant).
func swallow_click() -> void:
	_swallowed[0] = true

func is_held(ability: String) -> bool:
	if TouchControls.on:
		return TouchControls.held.has(ability) or _touched.has(ability)
	var slot := slots.find(ability)
	return Input.is_action_pressed(KEYS[slot]["input"]) and not _swallowed.has(slot)

func just_pressed(ability: String) -> bool:
	if TouchControls.on:
		return _touched.has(ability)
	var slot := slots.find(ability)
	return Input.is_action_just_pressed(KEYS[slot]["input"]) and not _swallowed.has(slot)
