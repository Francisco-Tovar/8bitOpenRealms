extends Node2D
## The camp: where every run starts and ends. The hero walks around the fire and uses what stands
## there with a click: the fire (Camp), the Shady Dealer, the coffer (Stash), the Old Master (Job) and the
## standing stone, which leads out into the world.

const HERO := preload("res://src/Player/Warrior.tscn")
const WORLD := "res://src/Main.tscn"
const START := "res://src/UI/StartScreen.tscn"

@onready var camera: Camera2D = $Camera2D
@onready var ui_root: Control = $CanvasLayer/UI
@onready var fade_overlay: ColorRect = $CanvasLayer/UI/FadeOverlay

var current_instance: PlayerBase = null
var coffer: Coffer
var master: CampSpot
var gate: CampSpot
var _camp_fire: CampFire
var _camp_backdrop: ColorRect
var _camp_equip_modal: EquipmentModal
var _camp_talent_modal: TalentTreeModal
var _fire_panel: FirePanel
var _job_panel: JobPanel
var _menu: PanelContainer
var _options: OptionsPanel
var _camp_banner_lbl: Label
var _leaving := false
var _bar_buttons: Dictionary = {} # Button -> its text with the key

func _ready() -> void:
	y_sort_enabled = true
	WorldManager.enabled = false
	TestHeroes.stock() # One who fell gets up again
	StatBus.selected_character = Camp.job()
	_build_ui()
	_place_things()
	_wake_hero($HeroPos.position)

	StatBus.vendor_opened.connect(_open_camp_trade)
	StatBus.fire_opened.connect(_toggle.bind(_fire_panel))
	StatBus.camp_changed.connect(_on_camp_changed)
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_overlay.color.a = 1.0
	create_tween().tween_property(fade_overlay, "color:a", 0.0, 0.5)
	$FireAmbience.finished.connect($FireAmbience.play)
	$FireAmbience.play()
	AudioManager.play_music("camp")

func _process(_delta: float) -> void:
	camera.global_position = current_instance.global_position if is_instance_valid(current_instance) else _camp_fire.global_position

# --- The place ------------------------------------------------------------------

func _place_things() -> void:
	# The merchant keeps to the dark clearing on the left, away from the fire
	var merchant := VendorNPC.new()
	merchant.scale = Vector2(4.0, 4.0)
	merchant.position = Vector2(155.0, 372.0)
	add_child(merchant)

	_camp_fire = CampFire.new()
	_camp_fire.position = $Fireplace.position
	_camp_fire.sound = $FireAmbience
	add_child(_camp_fire)

	coffer = Coffer.new()
	coffer.position = Vector2(1215.0, 300.0)
	coffer.used.connect(_toggle_coffer)
	add_child(coffer)

	master = CampSpot.new()
	master.setup(load("res://src/Assets/World/npc/master.png"), "Old Master", "change or learn a job", Vector2(20, 8), 4)
	master.seconds_per_frame = 0.4
	master.body.flip_h = true # He holds his lantern toward the fire
	master.position = Vector2(1200.0, 700.0)
	master.shadow = Vector2(2, 14)
	var lantern := CampSpot.make_glow(Color(1.0, 0.6, 0.2, 0.42), 40)
	lantern.position = Vector2(-16, -19)
	master.add_child(lantern)
	master.used.connect(_toggle.bind(_job_panel))
	add_child(master)

	gate = CampSpot.new()
	gate.setup(null, "The Standing Stone", "set out into the dark", Vector2.ZERO)
	gate.click_area = Rect2(-26, -46, 52, 52)
	gate.position = $Gate.position
	gate.reach = 34.0
	gate.used.connect(_set_out)
	add_child(gate)

func _wake_hero(at: Vector2) -> void:
	if is_instance_valid(current_instance):
		current_instance.free()
	current_instance = HERO.instantiate() as PlayerBase
	current_instance.position = at
	for extra: String in ["Camera2D", "PointLight2D"]:
		if current_instance.has_node(extra):
			current_instance.get_node(extra).enabled = false
	add_child(current_instance)
	SaveManager.apply_save(Job.now(), current_instance)
	current_instance.can_melee = false # No fighting at the camp
	current_instance.speed_scale = 4.0
	current_instance.scale = Vector2(4.0, 4.0) # The camp is painted four times as large as the world
	current_instance.avatar.sheathed = true
	current_instance.avatar.apply_equipment(current_instance.inventory)
	_camp_equip_modal.bind_player(current_instance)
	_camp_talent_modal.bind_player(current_instance)
	_job_panel.hero = current_instance
	_refresh_camp_banner()

# --- Windows --------------------------------------------------------------------

func _build_ui() -> void:
	var sign_over := InteractPrompt.new()
	ui_root.add_child(sign_over)

	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_HUD_CARD, SoulTheme.GOLD_BORDER, 2, 6, 10))
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.offset_top = 22.0
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(banner)
	_camp_banner_lbl = Label.new()
	SoulTheme.style_label(_camp_banner_lbl, 17, SoulTheme.GOLD_BRIGHT, 2)
	banner.add_child(_camp_banner_lbl)
	sign_over.clear_top = banner.offset_top + banner.get_combined_minimum_size().y + 6.0

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 14)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_bottom = -24.0
	ui_root.add_child(bar)
	for entry: Array in [["Gear  [I]", _toggle_camp_equipment], ["Talents  [T]", _toggle_camp_talents], ["Menu  [Esc]", _toggle_menu]]:
		var btn := Button.new()
		_bar_buttons[btn] = entry[0]
		btn.custom_minimum_size = Vector2(170, 46)
		btn.focus_mode = Control.FOCUS_NONE
		SoulTheme.style_button(btn, false, 17)
		btn.pressed.connect(entry[1])
		bar.add_child(btn)

	var touch := TouchControls.new()
	touch.camp = true
	touch.changed.connect(_name_buttons)
	ui_root.add_child(touch)
	_name_buttons()

	_camp_backdrop = ColorRect.new()
	_camp_backdrop.visible = false
	_camp_backdrop.color = SoulTheme.BACKDROP
	_camp_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(_camp_backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(center)

	_camp_equip_modal = EquipmentModal.new()
	_camp_talent_modal = TalentTreeModal.new()
	_fire_panel = FirePanel.new()
	_job_panel = JobPanel.new()
	_job_panel.chosen.connect(_change_job)
	_options = OptionsPanel.new()
	_menu = _build_menu()
	for window in _windows():
		window.visible = false
		if window.has_signal("closed"):
			window.connect("closed", _close_camp_modals)
		center.add_child(window)
	ui_root.move_child(fade_overlay, -1)

func _name_buttons() -> void:
	for btn: Button in _bar_buttons:
		btn.text = TouchControls.say(_bar_buttons[btn])
		btn.custom_minimum_size.y = 64.0 if TouchControls.on else 46.0

func _windows() -> Array[Control]:
	return [_camp_equip_modal, _camp_talent_modal, _fire_panel, _job_panel, _menu, _options]

func _build_menu() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_WINDOW, SoulTheme.GOLD_BORDER, 2, 6, 24))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	for entry: Array in [["Back to the Camp", _close_camp_modals], ["Options", func(): _show_only(_options)], ["Leave the Game", _leave]]:
		var btn := Button.new()
		btn.text = entry[0]
		btn.custom_minimum_size = Vector2(260, 48)
		SoulTheme.style_button(btn, col.get_child_count() == 0, 17)
		btn.pressed.connect(entry[1])
		col.add_child(btn)
	return panel

func _window_open() -> bool:
	return _windows().any(func(window: Control) -> bool: return window.visible)

func _show_only(shown: Control) -> void:
	for window in _windows():
		window.visible = window == shown
	_camp_backdrop.visible = true
	if is_instance_valid(current_instance):
		current_instance.velocity = Vector2.ZERO
		current_instance.set_physics_process(false)
		current_instance.avatar.set_anim_state("idle")
	if shown.has_method("refresh_all"):
		shown.call("refresh_all")

func _toggle(window: Control) -> void:
	if window.visible:
		_close_camp_modals()
	elif not _window_open() and not _leaving:
		AudioManager.play("ui_open")
		_show_only(window)

func _close_camp_modals() -> void:
	if _camp_equip_modal.coffer.visible and _camp_equip_modal.visible:
		coffer.set_open(false)
	elif _window_open():
		AudioManager.play("ui_close")
	for window in _windows():
		window.visible = false
	_camp_backdrop.visible = false
	StatBus.hide_tooltip.emit()
	if is_instance_valid(current_instance):
		current_instance.set_physics_process(not _leaving)
		SaveManager.save_character(Job.now(), current_instance)
	_refresh_camp_banner()

func _refresh_camp_banner() -> void:
	if not is_instance_valid(current_instance):
		return
	var points := current_instance.talents.get_unspent_points()
	_camp_banner_lbl.text = ("TEST   |   " if TestHeroes.on else "") + "Level %d %s   |   %d gold   |   %d embers" % [current_instance.level, Job.now(), current_instance.gold, Camp.embers()] \
		+ ("   |   %d talent point%s to spend" % [points, "" if points == 1 else "s"] if points > 0 else "")

func _toggle_camp_equipment() -> void:
	if not _camp_equip_modal.visible:
		_camp_equip_modal.set_merchant(null)
	_toggle(_camp_equip_modal)

func _toggle_camp_talents() -> void:
	_toggle(_camp_talent_modal)

func _toggle_menu() -> void:
	_toggle(_menu)

func _open_camp_trade(npc: VendorNPC) -> void:
	if not _window_open():
		_camp_equip_modal.set_merchant(npc)
		_toggle(_camp_equip_modal)
	elif _camp_equip_modal.visible and _camp_equip_modal.vendor.visible:
		_close_camp_modals()

func _toggle_coffer() -> void:
	if _window_open():
		if _camp_equip_modal.visible and _camp_equip_modal.coffer.visible:
			_close_camp_modals()
		return
	# He looks on while the lid swings up; the window follows
	coffer.set_open(true)
	_camp_equip_modal.open_coffer()
	_show_only(_camp_equip_modal)
	_camp_equip_modal.modulate.a = 0.0
	_camp_backdrop.modulate.a = 0.0
	var show := create_tween()
	show.tween_interval(0.42)
	show.tween_property(_camp_equip_modal, "modulate:a", 1.0, 0.18)
	show.parallel().tween_property(_camp_backdrop, "modulate:a", 1.0, 0.18)

func _change_job(job: String) -> void:
	var at := current_instance.position
	Job.change_to(job, current_instance)
	AudioManager.play("portal")
	_wake_hero(at)
	_close_camp_modals()
	current_instance.avatar.modulate = Color(3.0, 2.6, 1.6)
	create_tween().tween_property(current_instance.avatar, "modulate", Color.WHITE, 0.5)

func _on_camp_changed() -> void:
	if _camp_fire.refresh():
		_close_camp_modals() # To see it grow
	current_instance.recalculate_stats()
	current_instance.hp = current_instance.max_hp

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_I, KEY_C, KEY_TAB, KEY_B: _toggle_camp_equipment()
			KEY_T, KEY_K: _toggle_camp_talents()
			KEY_F10 when OS.is_debug_build(): # For testing: embers without a fight
				Camp.bring_home(50)
				_fire_panel.refresh_all()
				_refresh_camp_banner()
			KEY_ESCAPE:
				if _window_open():
					_close_camp_modals()
				else:
					_toggle_menu()
			_: return
		get_viewport().set_input_as_handled()

# --- Leaving --------------------------------------------------------------------

func _set_out() -> void:
	if _leaving or _window_open():
		return
	Camp.fill_flasks(current_instance)
	SaveManager.save_character(Job.now(), current_instance)
	AudioManager.play("portal")
	_fade_to(WORLD, 0.6)

func _leave() -> void:
	_close_camp_modals()
	_fade_to(START, 0.35)

func _fade_to(scene: String, seconds: float) -> void:
	_leaving = true
	current_instance.velocity = Vector2.ZERO
	current_instance.set_physics_process(false)
	current_instance.avatar.set_anim_state("idle")
	var fade := create_tween()
	fade.tween_property(fade_overlay, "color:a", 1.0, seconds)
	await fade.finished
	get_tree().change_scene_to_file(scene)
