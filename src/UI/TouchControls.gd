extends Control
class_name TouchControls
## Everything a phone needs in place of mouse and keyboard: a stick under the left thumb wherever it
## lands, and big buttons under the right one. Holding the attack button strikes at the nearest foe;
## dragging it aims. Whatever is in reach gets a button of its own, and can be tapped as well.
## Appears with the first touch and goes away as soon as a mouse or key is used, unless the player
## has switched mobile mode on or off for good in the options.
## Sits in the HUD and at the camp; the hero reads the static values (see ActionBar and PlayerBase).

signal changed # Touch or mouse
signal gear_wanted
signal talents_wanted
signal menu_wanted

const STICK_REACH := 80.0
const DEAD_ZONE := 0.22
const AIM_FROM := 26.0 # Dragging the attack button further than this takes over the aiming
const AUTO_AIM := {"melee": 95.0, "ranged": 190.0}
const TAP_SLACK := 22.0 # A fingertip is no arrow
const PHONE_HEIGHT := 600.0 # Screens lower than this (in real, not device pixels) get everything larger
const PHONE_VIEW := 700.0 # So many units of height are left there; the windows need about 660

static var on := is_phone()
static var mode := "auto" # "auto", "on" or "off", from the options
static var move := Vector2.ZERO
static var aim := Vector2.ZERO # Where the attack button is dragged; zero for the nearest foe
static var held := {} # Abilities under a finger
static var offered: Node2D = null # What the use button would use
static var _fresh := {} # Abilities pressed since the last look

var camp := false # No fighting there, and its own row of buttons
var _fingers := {} # Finger -> {"on": what it holds, "from": where it came down, "at", "since"}
var _last_touch := -10.0
var _last_tap := {"time": -10.0, "at": Vector2.ZERO}
var _turn_note: CanvasLayer

func _ready() -> void:
	add_to_group("touch_controls")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS
	_turn_note = _make_turn_note()
	add_child(_turn_note)
	get_window().size_changed.connect(_fit)
	_fit()

func _exit_tree() -> void:
	let_go()

## The hero stops doing whatever the fingers told him.
static func let_go() -> void:
	offered = null
	move = Vector2.ZERO
	aim = Vector2.ZERO
	held.clear()
	_fresh.clear()

static func take_presses() -> Dictionary:
	var pressed := _fresh
	_fresh = {}
	return pressed

## Words for the fingers: no keys, and nobody clicks.
static func say(text: String) -> String:
	if not on:
		return text
	var keys := RegEx.create_from_string("\\s*\\[(I|T|Esc)\\]")
	return keys.sub(text, "", true).replace("Double-Click or Ctrl+Click", "Double-Tap").replace("Double-Click", "Double-Tap").replace("Ctrl+Click", "Double-Tap").replace("Click", "Tap").strip_edges()

## Where the hero strikes, seen from him.
static func aim_from(hero: PlayerBase) -> Vector2:
	if aim != Vector2.ZERO:
		return aim * 100.0
	var ranged: bool = WeaponClass.of(hero.inventory.equipment[0]).has("ranged")
	var best := Vector2.ZERO
	var reach: float = AUTO_AIM["ranged" if ranged else "melee"]
	for foe: Node2D in hero.get_tree().get_nodes_in_group("enemies"):
		var way := foe.global_position - hero.global_position
		if way.length() < reach and not foe.get("is_dead"):
			reach = way.length()
			best = way
	if best != Vector2.ZERO:
		return best
	return (move if move != Vector2.ZERO else hero.facing) * 60.0

# --- Which world are we in: fingers or mouse --------------------------------------

static func is_phone() -> bool:
	return OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")

static func set_mode(wanted: String) -> void:
	mode = wanted
	Input.emulate_touch_from_mouse = mode == "on" # So that the buttons can be tried with a mouse
	var now := mode == "on" or mode == "auto" and is_phone()
	var tree := Engine.get_main_loop() as SceneTree
	for node: TouchControls in tree.get_nodes_in_group("touch_controls"):
		node._change(now)
	on = now

## What finger, mouse and keys suggest; the player's own choice comes first.
func _set_on(now: bool) -> void:
	if mode == "auto":
		_change(now)

func _change(now: bool) -> void:
	if on == now:
		return
	on = now
	_fingers.clear()
	let_go()
	_fit()
	changed.emit()

## Phones show the same picture on a tenth of the area: fill the whole screen and enlarge it.
func _fit() -> void:
	var window := get_window()
	var pixels := Vector2(window.size)
	var real_height := pixels.y / maxf(1.0, DisplayServer.screen_get_scale())
	var phone := on and real_height < PHONE_HEIGHT and pixels.x > pixels.y
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND if on else Window.CONTENT_SCALE_ASPECT_KEEP
	var base := Vector2(window.content_scale_size)
	window.content_scale_factor = base.y / PHONE_VIEW if phone else 1.0
	_turn_note.visible = on and pixels.y > pixels.x * 1.1

func _make_turn_note() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 100
	var back := ColorRect.new()
	back.color = Color(0.03, 0.028, 0.035)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(back)
	var lbl := Label.new()
	lbl.text = "Turn your phone\non its side"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	SoulTheme.style_label(lbl, 100, SoulTheme.GOLD_BRIGHT)
	layer.add_child(lbl)
	return layer

# --- Fingers ----------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if event is InputEventScreenTouch:
		_last_touch = now
		if event.pressed:
			_set_on(true)
			_finger_down(event.index, event.position, now)
		else:
			_finger_up(event.index, event.position, now, event.canceled)
	elif event is InputEventScreenDrag:
		_last_touch = now
		if _fingers.has(event.index):
			_fingers[event.index]["at"] = event.position
			_read_sticks()
	elif event is InputEventKey:
		_set_on(false)
	elif event is InputEventMouse:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			if on and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				# Not every browser tells double taps
				event.double_click = now - _last_tap["time"] < 0.4 and event.position.distance_to(_last_tap["at"]) < 40.0
				_last_tap = {"time": -10.0 if event.double_click else now, "at": event.position}
		elif on and now - _last_touch > 1.0 and (event is InputEventMouseButton or event.relative.length() > 1.0):
			_set_on(false)

func _finger_down(finger: int, at: Vector2, now: float) -> void:
	if not is_playing():
		return
	var what := thing_at(at)
	_fingers[finger] = {"on": what, "from": at, "at": at, "since": now}
	match what:
		"use":
			if is_instance_valid(offered):
				_use_now(offered)
		"gear":
			gear_wanted.emit()
		"talents":
			talents_wanted.emit()
		"menu":
			menu_wanted.emit()
		"stick", "world":
			pass
		_:
			held[what] = true
			_fresh[what] = true
	_read_sticks()

func _finger_up(finger: int, at: Vector2, now: float, canceled: bool) -> void:
	if not _fingers.has(finger):
		return
	var was: Dictionary = _fingers[finger]
	_fingers.erase(finger)
	if ActionBar.ABILITIES.has(was["on"]) and not _fingers.values().any(func(f: Dictionary) -> bool: return f["on"] == was["on"]):
		held.erase(was["on"])
	_read_sticks()
	# A short touch that stayed in place is a tap on the world
	if not canceled and was["on"] in ["stick", "world"] and now - float(was["since"]) < 0.35 and at.distance_to(was["from"]) < 24.0 and not _button_at(at):
		var hero := _hero()
		if hero and is_playing():
			hero.click_world(InteractPrompt.to_world(hero, at), TAP_SLACK)

func _read_sticks() -> void:
	move = Vector2.ZERO
	aim = Vector2.ZERO
	for finger: Dictionary in _fingers.values():
		var way: Vector2 = finger["at"] - finger["from"]
		if finger["on"] == "stick":
			var pull := (way / STICK_REACH).limit_length(1.0)
			move = pull if pull.length() > DEAD_ZONE else Vector2.ZERO
			if way.length() > STICK_REACH: # The stick comes along
				finger["from"] = finger["at"] - way.limit_length(STICK_REACH)
		elif finger["on"] == "attack" and way.length() > AIM_FROM:
			aim = way.normalized()

func _button_at(at: Vector2) -> bool:
	for btn: Control in get_tree().root.find_children("*", "BaseButton", true, false):
		if btn.is_visible_in_tree() and btn.get_global_rect().has_point(at):
			return true
	return false

func _hero() -> PlayerBase:
	return get_tree().get_first_node_in_group("player") as PlayerBase

## Fingers steer the hero, unless a window is open or he is dead.
func is_playing() -> bool:
	var hero := _hero()
	return on and hero != null and hero.is_physics_processing() and not get_tree().paused and not hero.is_dead

func _process(_delta: float) -> void:
	visible = is_playing()
	if not visible:
		if not _fingers.is_empty():
			_fingers.clear()
		let_go()
		return
	_find_use()
	queue_redraw()

# --- Things in reach --------------------------------------------------------------

func _find_use() -> void:
	var hero := _hero()
	offered = null
	var nearest := INF
	for thing: Node2D in get_tree().get_nodes_in_group("prompts") + get_tree().get_nodes_in_group("pickups"):
		if thing is DroppedItem and (thing.is_flying or thing.item_resource == null):
			continue
		var far := thing.global_position.distance_to(hero.global_position)
		var near_enough: bool = thing.call("shows_prompt_to", hero) if camp else thing.call("is_in_reach_of", hero)
		if far < nearest and near_enough:
			nearest = far
			offered = thing

func _use_now(thing: Node2D) -> void:
	if thing is DroppedItem:
		thing.pick_up(_hero())
	else:
		thing.call("use")

func use_words() -> PackedStringArray:
	if offered is DroppedItem:
		return ["Pick up", offered.item_resource.name]
	var words: PackedStringArray = offered.call("prompt")
	var verb := words[1].trim_prefix("Click to ")
	return [verb.left(1).to_upper() + verb.substr(1), words[0]]

# --- Where the buttons are --------------------------------------------------------

## Middle and half width of every button, for the size of this screen.
func buttons() -> Dictionary:
	var w := size.x
	var h := size.y
	var all := {}
	if not camp:
		all = {
			"attack": [Vector2(w - 135, h - 130), 78.0],
			"roll": [Vector2(w - 288, h - 90), 52.0],
			"whirlwind": [Vector2(w - 268, h - 222), 52.0],
			"block": [Vector2(w - 135, h - 282), 52.0],
			"health": [Vector2(w - 400, h - 74), 40.0],
			"stamina": [Vector2(w - 390, h - 172), 40.0],
			"gear": [Vector2(58, 186), 36.0],
			"talents": [Vector2(144, 186), 36.0],
			"menu": [Vector2(230, 186), 36.0],
		}
		if not Job.can_guard():
			all.erase("block")
	return all

func use_rect() -> Rect2:
	var wide := minf(360.0, size.x * 0.3)
	return Rect2(size.x * 0.5 - wide * 0.5, size.y - (190.0 if camp else 104.0), wide, 78.0)

func thing_at(at: Vector2) -> String:
	if is_instance_valid(offered) and use_rect().grow(8.0).has_point(at):
		return "use"
	var spots := buttons()
	for what: String in spots:
		var half: float = spots[what][1] + 6.0
		if Rect2(spots[what][0] - Vector2(half, half), Vector2(half, half) * 2.0).has_point(at):
			return what
	if at.x < size.x * 0.42 and at.y > size.y * 0.32 and not _button_at(at):
		return "stick"
	return "world"

# --- Looks ------------------------------------------------------------------------

func _draw() -> void:
	var hero := _hero()
	if hero == null:
		return
	_draw_stick()
	if is_instance_valid(offered):
		_draw_use()
	var spots := buttons()
	for what: String in spots:
		_draw_button(what, spots[what][0], spots[what][1], hero)

func _draw_stick() -> void:
	var from := Vector2(170, size.y - 150)
	var knob := from
	var alpha := 0.35
	for finger: Dictionary in _fingers.values():
		if finger["on"] == "stick":
			from = finger["from"]
			knob = from + (finger["at"] - from).limit_length(STICK_REACH)
			alpha = 0.8
	draw_circle(from, STICK_REACH + 14.0, Color(0.05, 0.045, 0.055, alpha * 0.45))
	draw_arc(from, STICK_REACH + 14.0, 0.0, TAU, 40, Color(SoulTheme.GOLD_BORDER, alpha), 4.0)
	draw_circle(knob, 40.0, Color(0.16, 0.15, 0.17, minf(1.0, alpha + 0.15)))
	draw_arc(knob, 40.0, 0.0, TAU, 32, Color(SoulTheme.GOLD_BRIGHT, alpha), 4.0)

func _draw_use() -> void:
	var rect := use_rect()
	draw_style_box(SoulTheme.make_panel_style(SoulTheme.BG_HUD_CARD, SoulTheme.GOLD_BORDER, 2, 5, 8), rect)
	var words := use_words()
	var tint: Color = ItemData.get_rarity_color(offered.item_resource.rarity) if offered is DroppedItem else SoulTheme.TEXT_MUTED
	_write(words[0], rect.position + Vector2(0, 32), rect.size.x, 21, SoulTheme.GOLD_BRIGHT)
	_write(words[1], rect.position + Vector2(0, 60), rect.size.x, 17, tint)

func _write(text: String, at: Vector2, width: float, font_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	while font_size > 11 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width - 20.0:
		font_size -= 1
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 5, Color(0.02, 0.018, 0.02, 0.95))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)

func _draw_button(what: String, at: Vector2, half: float, hero: PlayerBase) -> void:
	var down: bool = held.has(what)
	var rect := Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0)
	draw_style_box(SoulTheme.make_slot_style(SoulTheme.GOLD_BRIGHT if down else SoulTheme.GOLD_BORDER), rect)
	if down:
		draw_rect(rect.grow(3.0), SoulTheme.GOLD_BRIGHT, false, 5.0)
	var look := _look_of(what, hero)
	var pad := half * 0.36
	var icon: Texture2D = look["icon"]
	if icon:
		draw_texture_rect(icon, rect.grow(-pad), false, Color.WHITE if look["ready"] else Color(0.4, 0.4, 0.45, 0.7))
	if look["text"] != "":
		_write(look["text"], Vector2(rect.position.x, rect.end.y - 9.0), rect.size.x, 17 if half > 45.0 else 15, SoulTheme.TEXT_CREAM)
	if what == "attack" and aim != Vector2.ZERO:
		var tip := at + aim * (half + 26.0)
		draw_colored_polygon(PackedVector2Array([tip, tip - aim * 20.0 + aim.orthogonal() * 14.0, tip - aim * 20.0 - aim.orthogonal() * 14.0]), SoulTheme.GOLD_BRIGHT)

func _look_of(what: String, hero: PlayerBase) -> Dictionary:
	var inv := hero.inventory
	var icon := ""
	var text := ""
	var ready := true
	match what:
		"gear": icon = "ARMORS/ARMOR 4"
		"talents":
			icon = "SCROLLS/SCROLL 4"
			var points := hero.talents.get_unspent_points() if hero.talents else 0
			text = "+%d" % points if points > 0 else ""
		"menu":
			return {"icon": null, "text": "Menu", "ready": true}
		"attack":
			if inv.equipment[0]:
				return {"icon": inv.equipment[0].icon, "text": "", "ready": true}
			icon = ActionBar.ABILITIES["attack"]["icon"]
		"block":
			var guard: ItemData = inv.active_shield() if inv.active_shield() else inv.equipment[0]
			text = ActionBar.TWO_HAND_PARRY["name"] if inv.only_parries() else "Block"
			if guard:
				return {"icon": guard.icon, "text": text, "ready": true}
			icon = ActionBar.ABILITIES["block"]["icon"]
		"whirlwind":
			var wait := hero.whirlwind_cooldown_timer
			icon = Job.of(Job.now())["special"]["icon"]
			ready = wait <= 0.05 and hero.mp >= hero.special_cost()
			text = Job.short_special() if wait <= 0.05 else "%.1fs" % wait
		"roll":
			icon = ActionBar.info(what)["icon"]
			ready = hero.can_roll()
			text = ActionBar.info(what)["name"] if hero.roll_cooldown_timer <= 0.05 else "%.1fs" % hero.roll_cooldown_timer
		"health", "stamina":
			var left := inv.count_consumables_by_kind(what == "health")
			icon = ActionBar.ABILITIES[what]["icon"]
			text = "x%d" % left
			ready = left > 0
		_:
			icon = ActionBar.ABILITIES[what]["icon"]
			text = ActionBar.ABILITIES[what]["name"]
	return {"icon": load("res://src/Assets/INVENTORY ICONS/%s.png" % icon), "text": text, "ready": ready}
