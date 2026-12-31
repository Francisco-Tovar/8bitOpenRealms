extends Control
class_name SoulHUD
## Full-screen Fantasy RPG HUD inspired by SOUL:
## - Top-Left: Gold-rimmed Hero Portrait + Level Badge, HP/Stamina/XP bars, Gold, [T] Talent Points prompt
## - Top-Center: Dynamic Boss Health Bar
## - Top-Right: Gold-rimmed Tactical Minimap, Objective Tracker, Sliding Rarity Loot Toast Stack
## - Bottom-Center: 6-Slot Action & Potion Hotbar + [I] Equipment & [T] Talents buttons
## - Centered Modals: EquipmentModal ([I]/[C]/[Tab]), TalentTreeModal ([T]), Pause Menu ([Esc]), Safe Abandon ([R])

class MinimapCanvas extends Control:
	var hud: SoulHUD = null
	func _draw() -> void:
		if hud:
			hud._draw_minimap(self)

var player_ref: PlayerBase = null

# Top-Left widgets
var _portrait_vpc: SubViewportContainer
var _portrait_vp: SubViewport
var portrait_avatar: WarriorAvatar
var _level_lbl: Label
var _hp_bar: ProgressBar
var _hp_lbl: Label
var _mp_bar: ProgressBar
var _mp_lbl: Label
var _xp_bar: ProgressBar
var _gold_lbl: Label
var _talent_prompt_btn: Button

# Top-Center Boss Bar
var _boss_box: PanelContainer
var _boss_name_lbl: Label
var _boss_hp_bar: ProgressBar
var _boss_hp_lbl: Label

# Top-Right Minimap, Objective & Loot Toasts
var _minimap_canvas: MinimapCanvas
var _objective_lbl: Label
var _toast_vbox: VBoxContainer

# Bottom Hotbar
var _hotbar_slots: Array[PanelContainer] = []

# Modal Backdrop & Windows
var _modal_backdrop: ColorRect
var _equip_modal: EquipmentModal
var _talent_modal: TalentTreeModal
var _pause_modal: PanelContainer

var _abandon_confirm_pending: bool = false
var _abandon_confirm_timer: float = 0.0

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_hud()
	_connect_signals()

	# Instance TooltipUI on top for ground-item hover tooltips
	var tooltip_scene = preload("res://src/UI/TooltipUI.tscn")
	var tooltip_inst = tooltip_scene.instantiate()
	add_child(tooltip_inst)

func _connect_signals() -> void:
	if not StatBus: return
	StatBus.hp_changed.connect(_on_hp_changed)
	StatBus.mp_changed.connect(_on_mp_changed)
	StatBus.exp_changed.connect(_on_exp_changed)
	StatBus.leveled_up.connect(_on_leveled_up)
	StatBus.gold_changed.connect(_on_gold_changed)
	StatBus.talent_points_changed.connect(_on_talent_points_changed)
	StatBus.loot_acquired.connect(_on_loot_acquired)
	StatBus.stats_updated.connect(func(_a,_d,_s,_x,_v,_w): _sync_player())

func _sync_player() -> void:
	if not is_inside_tree(): return
	if not is_instance_valid(player_ref):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player_ref = players[0]
			if player_ref.inventory and not player_ref.inventory.inventory_changed.is_connected(_on_player_inventory_changed):
				player_ref.inventory.inventory_changed.connect(_on_player_inventory_changed)
			_equip_modal.bind_player(player_ref)
			_talent_modal.bind_player(player_ref)
			_refresh_unit_frame()
			_refresh_hotbar()

func _on_player_inventory_changed() -> void:
	_refresh_portrait_avatar()
	_refresh_hotbar()

func _refresh_portrait_avatar() -> void:
	if is_instance_valid(portrait_avatar) and is_instance_valid(player_ref) and player_ref.inventory:
		portrait_avatar.apply_equipment(player_ref.inventory)

func _build_hud() -> void:
	# ── 1. TOP-LEFT HERO UNIT FRAME ──────────────────────────────────────
	var tl_root := VBoxContainer.new()
	tl_root.position = Vector2(18, 16)
	tl_root.add_theme_constant_override("separation", 6)
	tl_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(tl_root)

	var unit_hbox := HBoxContainer.new()
	unit_hbox.add_theme_constant_override("separation", 10)
	tl_root.add_child(unit_hbox)

	var portrait_frame := PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(64, 64)
	portrait_frame.tooltip_text = "Equipment & Inventory [I]"
	portrait_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	portrait_frame.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(Color(0.08, 0.10, 0.20, 0.96), SoulTheme.GOLD_BRIGHT, 2, 6, 4))
	portrait_frame.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			toggle_equipment()
	)
	unit_hbox.add_child(portrait_frame)

	var p_overlay := Control.new()
	p_overlay.clip_contents = true
	p_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(p_overlay)

	_portrait_vpc = SubViewportContainer.new()
	_portrait_vpc.name = "PortraitViewportContainer"
	_portrait_vpc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait_vpc.custom_minimum_size = Vector2(56, 56)
	_portrait_vpc.stretch = true
	_portrait_vpc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_overlay.add_child(_portrait_vpc)

	_portrait_vp = SubViewport.new()
	_portrait_vp.name = "PortraitViewport"
	_portrait_vp.size = Vector2i(56, 56)
	_portrait_vp.transparent_bg = true
	_portrait_vp.handle_input_locally = false
	_portrait_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_portrait_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_portrait_vpc.add_child(_portrait_vp)

	portrait_avatar = WarriorAvatar.new()
	portrait_avatar.name = "HUDWarriorAvatar"
	portrait_avatar.position = Vector2(27.0, 38.0)
	portrait_avatar.scale = Vector2(2.4, 2.4)
	_portrait_vp.add_child(portrait_avatar)

	var lvl_pill := PanelContainer.new()
	lvl_pill.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	lvl_pill.offset_left = -26
	lvl_pill.offset_top = -20
	lvl_pill.offset_right = 2
	lvl_pill.offset_bottom = 2
	lvl_pill.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(Color(0.06, 0.08, 0.16, 0.98), SoulTheme.GOLD_BRIGHT, 1, 4, 2))
	p_overlay.add_child(lvl_pill)

	_level_lbl = Label.new()
	_level_lbl.text = "1"
	_level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SoulTheme.style_label(_level_lbl, 12, SoulTheme.GOLD_BRIGHT, 1)
	lvl_pill.add_child(_level_lbl)

	var bars_vbox := VBoxContainer.new()
	bars_vbox.add_theme_constant_override("separation", 4)
	unit_hbox.add_child(bars_vbox)

	# HP Bar
	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(236, 22)
	_hp_bar.show_percentage = false
	_hp_bar.add_theme_stylebox_override("background", SoulTheme.make_bar_bg(4))
	_hp_bar.add_theme_stylebox_override("fill", SoulTheme.make_bar_fill(SoulTheme.HP_RED, 4))
	bars_vbox.add_child(_hp_bar)

	_hp_lbl = Label.new()
	_hp_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SoulTheme.style_label(_hp_lbl, 13, Color.WHITE, 2)
	_hp_bar.add_child(_hp_lbl)

	# Stamina Bar
	_mp_bar = ProgressBar.new()
	_mp_bar.custom_minimum_size = Vector2(204, 15)
	_mp_bar.show_percentage = false
	_mp_bar.add_theme_stylebox_override("background", SoulTheme.make_bar_bg(3))
	_mp_bar.add_theme_stylebox_override("fill", SoulTheme.make_bar_fill(SoulTheme.STAM_GREEN, 3))
	bars_vbox.add_child(_mp_bar)

	_mp_lbl = Label.new()
	_mp_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SoulTheme.style_label(_mp_lbl, 11, Color.WHITE, 2)
	_mp_bar.add_child(_mp_lbl)

	# XP Bar
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(204, 6)
	_xp_bar.show_percentage = false
	_xp_bar.add_theme_stylebox_override("background", SoulTheme.make_bar_bg(2))
	_xp_bar.add_theme_stylebox_override("fill", SoulTheme.make_bar_fill(SoulTheme.XP_BLUE, 2))
	bars_vbox.add_child(_xp_bar)

	# Gold & Talent Prompt Row
	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 12)
	tl_root.add_child(meta_row)

	var gold_pill := PanelContainer.new()
	gold_pill.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_HUD_CARD, SoulTheme.GOLD_DIM, 1, 4, 5))
	meta_row.add_child(gold_pill)

	_gold_lbl = Label.new()
	_gold_lbl.text = "Gold: 0"
	SoulTheme.style_label(_gold_lbl, 13, Color(1.0, 0.85, 0.30), 2)
	gold_pill.add_child(_gold_lbl)

	_talent_prompt_btn = Button.new()
	_talent_prompt_btn.text = "[T] 1 point to spend"
	SoulTheme.style_button(_talent_prompt_btn, true, 12)
	_talent_prompt_btn.pressed.connect(func(): toggle_talents())
	meta_row.add_child(_talent_prompt_btn)

	# ── 2. TOP-CENTER BOSS HEALTH BAR ────────────────────────────────────
	_boss_box = PanelContainer.new()
	_boss_box.visible = false
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_box.custom_minimum_size = Vector2(460, 54)
	_boss_box.position = Vector2(-230, 16)
	_boss_box.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_HUD_CARD, SoulTheme.GOLD_BORDER, 2, 5, 8))
	add_child(_boss_box)

	var boss_vbox := VBoxContainer.new()
	boss_vbox.add_theme_constant_override("separation", 4)
	_boss_box.add_child(boss_vbox)

	_boss_name_lbl = Label.new()
	_boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SoulTheme.style_label(_boss_name_lbl, 15, SoulTheme.GOLD_BRIGHT, 2)
	boss_vbox.add_child(_boss_name_lbl)

	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.custom_minimum_size = Vector2(436, 18)
	_boss_hp_bar.show_percentage = false
	_boss_hp_bar.add_theme_stylebox_override("background", SoulTheme.make_bar_bg(3))
	_boss_hp_bar.add_theme_stylebox_override("fill", SoulTheme.make_bar_fill(Color(0.84, 0.14, 0.16), 3))
	boss_vbox.add_child(_boss_hp_bar)

	_boss_hp_lbl = Label.new()
	_boss_hp_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_boss_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SoulTheme.style_label(_boss_hp_lbl, 12, Color.WHITE, 2)
	_boss_hp_bar.add_child(_boss_hp_lbl)

	# ── 3. TOP-RIGHT MINIMAP, OBJECTIVE TRACKER & LOOT TOASTS ────────────
	var tr_vbox := VBoxContainer.new()
	tr_vbox.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_vbox.offset_left = -280
	tr_vbox.offset_top = 16
	tr_vbox.offset_right = -18
	tr_vbox.offset_bottom = 520
	tr_vbox.add_theme_constant_override("separation", 8)
	tr_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr_vbox)

	var map_align := HBoxContainer.new()
	map_align.alignment = BoxContainer.ALIGNMENT_END
	map_align.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_vbox.add_child(map_align)

	var map_frame := PanelContainer.new()
	map_frame.custom_minimum_size = Vector2(156, 134)
	map_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_frame.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(Color(0.04, 0.06, 0.11, 0.92), SoulTheme.GOLD_BORDER, 2, 6, 4))
	map_align.add_child(map_frame)

	_minimap_canvas = MinimapCanvas.new()
	_minimap_canvas.hud = self
	_minimap_canvas.clip_contents = true
	_minimap_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_frame.add_child(_minimap_canvas)

	var obj_card := PanelContainer.new()
	obj_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_card.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_HUD_CARD, SoulTheme.SLATE_BORDER, 1, 4, 8))
	tr_vbox.add_child(obj_card)

	_objective_lbl = Label.new()
	_objective_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SoulTheme.style_label(_objective_lbl, 12, SoulTheme.TEXT_CREAM, 2)
	obj_card.add_child(_objective_lbl)

	_toast_vbox = VBoxContainer.new()
	_toast_vbox.add_theme_constant_override("separation", 6)
	_toast_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_vbox.add_child(_toast_vbox)

	# ── 4. BOTTOM-CENTER ACTION & POTION HOTBAR ──────────────────────────
	var bot_bar := PanelContainer.new()
	bot_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bot_bar.custom_minimum_size = Vector2(540, 68)
	bot_bar.offset_left = -270
	bot_bar.offset_top = -82
	bot_bar.offset_right = 270
	bot_bar.offset_bottom = -14
	bot_bar.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(Color(0.045, 0.065, 0.125, 0.94), SoulTheme.GOLD_BORDER, 2, 6, 6))
	add_child(bot_bar)

	var hb_row := HBoxContainer.new()
	hb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hb_row.add_theme_constant_override("separation", 8)
	bot_bar.add_child(hb_row)

	var hotbar_defs := [
		{"key": "LMB", "name": "Cleave", "icon": "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 4.png"},
		{"key": "RMB", "name": "Parry", "icon": "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 3.png"},
		{"key": "Q", "name": "Whirlwind", "icon": "res://src/Assets/INVENTORY ICONS/AXES/AXE 10.png"},
		{"key": "SPC", "name": "Leap", "icon": "res://src/Assets/INVENTORY ICONS/FOOTWEARS/FOOTWEAR 5.png"},
		{"key": "1", "name": "HP Pot", "icon": "res://src/Assets/INVENTORY ICONS/POTIONS/POTION 1.png"},
		{"key": "2", "name": "Stam Pot", "icon": "res://src/Assets/INVENTORY ICONS/POTIONS/POTION 3.png"},
		{"key": "I", "name": "Gear", "icon": "res://src/Assets/INVENTORY ICONS/ARMORS/ARMOR 4.png"},
		{"key": "T", "name": "Talents", "icon": "res://src/Assets/INVENTORY ICONS/SCROLLS/SCROLL 4.png"}
	]

	_hotbar_slots.clear()
	for i in range(hotbar_defs.size()):
		var d: Dictionary = hotbar_defs[i]
		var slot = _create_hotbar_slot(i, str(d["key"]), str(d["name"]), str(d["icon"]))
		hb_row.add_child(slot)
		_hotbar_slots.append(slot)

	# ── 5. CENTERED MODAL BACKDROP & WINDOWS ─────────────────────────────
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.visible = false
	_modal_backdrop.color = Color(0.01, 0.02, 0.05, 0.62)
	_modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_modal_backdrop)

	var modal_center := CenterContainer.new()
	modal_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(modal_center)

	_equip_modal = EquipmentModal.new()
	_equip_modal.visible = false
	_equip_modal.closed.connect(_close_all_modals)
	modal_center.add_child(_equip_modal)

	_talent_modal = TalentTreeModal.new()
	_talent_modal.visible = false
	_talent_modal.closed.connect(_close_all_modals)
	modal_center.add_child(_talent_modal)

	_pause_modal = _build_pause_modal()
	_pause_modal.visible = false
	modal_center.add_child(_pause_modal)

func _create_hotbar_slot(idx: int, key_txt: String, title_txt: String, icon_path: String) -> PanelContainer:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(54, 54)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_theme_stylebox_override("panel", SoulTheme.make_slot_style(SoulTheme.GOLD_DIM, SoulTheme.BG_SLOT, 2))

	var inner := Control.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(inner)

	var ic := TextureRect.new()
	ic.name = "Icon"
	ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ic.offset_left = 5
	ic.offset_top = 5
	ic.offset_right = -5
	ic.offset_bottom = -5
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(icon_path):
		ic.texture = load(icon_path)
	inner.add_child(ic)

	var key_lbl := Label.new()
	key_lbl.name = "KeyTag"
	key_lbl.text = key_txt
	key_lbl.position = Vector2(3, 1)
	key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SoulTheme.style_label(key_lbl, 10, SoulTheme.GOLD_BRIGHT, 2)
	inner.add_child(key_lbl)

	var badge := Label.new()
	badge.name = "Badge"
	badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	badge.offset_left = -36
	badge.offset_top = -16
	badge.offset_right = -3
	badge.offset_bottom = -1
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.text = title_txt if idx < 4 or idx >= 6 else "0"
	SoulTheme.style_label(badge, 9 if (idx < 4 or idx >= 6) else 12, SoulTheme.TEXT_CREAM, 2)
	inner.add_child(badge)

	box.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_on_hotbar_clicked(idx)
	)
	return box

func _on_hotbar_clicked(idx: int) -> void:
	_sync_player()
	match idx:
		2:
			if is_instance_valid(player_ref): player_ref.perform_whirlwind()
		4:
			if is_instance_valid(player_ref) and player_ref.inventory:
				player_ref.inventory.use_first_consumable(true, player_ref)
		5:
			if is_instance_valid(player_ref) and player_ref.inventory:
				player_ref.inventory.use_first_consumable(false, player_ref)
		6:
			toggle_equipment()
		7:
			toggle_talents()

func _build_pause_modal() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(320, 310)
	panel.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_WINDOW, SoulTheme.GOLD_BORDER, 2, 6, 18))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SoulTheme.style_label(title, 22, SoulTheme.GOLD_BRIGHT)
	vbox.add_child(title)

	var btn_resume := Button.new()
	btn_resume.text = "Resume"
	SoulTheme.style_button(btn_resume, true, 15)
	btn_resume.pressed.connect(_close_all_modals)
	vbox.add_child(btn_resume)

	var btn_eq := Button.new()
	btn_eq.text = "Equipment & Bag [I]"
	SoulTheme.style_button(btn_eq, false, 14)
	btn_eq.pressed.connect(toggle_equipment)
	vbox.add_child(btn_eq)

	var btn_tal := Button.new()
	btn_tal.text = "Talent Tree [T]"
	SoulTheme.style_button(btn_tal, false, 14)
	btn_tal.pressed.connect(toggle_talents)
	vbox.add_child(btn_tal)

	var btn_mute := Button.new()
	btn_mute.text = "Toggle Music [M]"
	SoulTheme.style_button(btn_mute, false, 14)
	btn_mute.pressed.connect(func(): if AudioManager: AudioManager.toggle_music())
	vbox.add_child(btn_mute)

	var btn_abandon := Button.new()
	btn_abandon.text = "Abandon Run to Camp (Loot Lost)"
	SoulTheme.style_button(btn_abandon, false, 13)
	btn_abandon.pressed.connect(_abandon_run_to_lobby)
	vbox.add_child(btn_abandon)

	return panel

func toggle_equipment() -> void:
	_sync_player()
	var open = not _equip_modal.visible
	_equip_modal.visible = open
	_talent_modal.visible = false
	_pause_modal.visible = false
	_modal_backdrop.visible = open
	get_tree().paused = open
	if open:
		_equip_modal.refresh_all()

func toggle_talents() -> void:
	_sync_player()
	var open = not _talent_modal.visible
	_talent_modal.visible = open
	_equip_modal.visible = false
	_pause_modal.visible = false
	_modal_backdrop.visible = open
	get_tree().paused = open
	if open:
		_talent_modal.refresh_all()

func toggle_pause() -> void:
	if _equip_modal.visible or _talent_modal.visible:
		_close_all_modals()
		return
	var open = not _pause_modal.visible
	_pause_modal.visible = open
	_modal_backdrop.visible = open
	get_tree().paused = open

func _close_all_modals() -> void:
	_equip_modal.visible = false
	_talent_modal.visible = false
	_pause_modal.visible = false
	_modal_backdrop.visible = false
	get_tree().paused = false
	if StatBus:
		StatBus.hide_tooltip.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_I, KEY_C, KEY_TAB, KEY_B:
				toggle_equipment()
				get_viewport().set_input_as_handled()
			KEY_T, KEY_K:
				toggle_talents()
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				toggle_pause()
				get_viewport().set_input_as_handled()
			KEY_R:
				# Preserve P0-1 fix: R never saves session loot/XP and requires double-tap confirmation
				if not _abandon_confirm_pending:
					_abandon_confirm_pending = true
					_abandon_confirm_timer = 3.0
					if is_instance_valid(player_ref) and StatBus:
						StatBus.spawn_text.emit(player_ref.global_position, "PRESS R AGAIN TO ABANDON RUN (LOOT LOST)", Color.ORANGE, true)
				else:
					_abandon_confirm_pending = false
					_abandon_run_to_lobby()
				get_viewport().set_input_as_handled()

func _abandon_run_to_lobby() -> void:
	_close_all_modals()
	if BulletManager:
		BulletManager.bullets.clear()
	if WorldManager and WorldManager.has_method("clear_session_state"):
		WorldManager.clear_session_state()
	get_tree().change_scene_to_file("res://src/UI/CharacterSelect.tscn")

func _process(delta: float) -> void:
	if _abandon_confirm_pending:
		_abandon_confirm_timer -= delta
		if _abandon_confirm_timer <= 0.0:
			_abandon_confirm_pending = false

	if not is_instance_valid(player_ref):
		_sync_player()

	_update_boss_bar()
	_update_objective_tracker()
	_update_hotbar_states()
	if _minimap_canvas:
		_minimap_canvas.queue_redraw()

func _refresh_unit_frame() -> void:
	if not is_instance_valid(player_ref): return
	_refresh_portrait_avatar()
	_level_lbl.text = str(player_ref.level)
	_on_hp_changed(player_ref.hp, player_ref.max_hp)
	_on_mp_changed(player_ref.mp, player_ref.max_mp)
	_on_exp_changed(player_ref.exp, player_ref.exp_required)
	_on_gold_changed(player_ref.gold)
	if player_ref.talents:
		_on_talent_points_changed(player_ref.talents.get_unspent_points())

func _refresh_hotbar() -> void:
	if not is_instance_valid(player_ref) or not player_ref.inventory or _hotbar_slots.size() < 8:
		return
	var inv := player_ref.inventory
	var lmb_badge: Label = _hotbar_slots[0].get_child(0).get_node("Badge")
	var rmb_badge: Label = _hotbar_slots[1].get_child(0).get_node("Badge")
	lmb_badge.text = "Cleave"
	rmb_badge.text = "Parry"

	var lmb_icon: TextureRect = _hotbar_slots[0].get_child(0).get_node("Icon")
	var rmb_icon: TextureRect = _hotbar_slots[1].get_child(0).get_node("Icon")
	if inv.equipment[0] != null and inv.equipment[0].icon != null:
		lmb_icon.texture = inv.equipment[0].icon
	elif ResourceLoader.exists("res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 4.png"):
		lmb_icon.texture = load("res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 4.png")
	if inv.equipment[6] != null and inv.equipment[6].icon != null:
		rmb_icon.texture = inv.equipment[6].icon
	elif ResourceLoader.exists("res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 3.png"):
		rmb_icon.texture = load("res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 3.png")

	var hp_cnt := player_ref.inventory.count_consumables_by_kind(true)
	var mp_cnt := player_ref.inventory.count_consumables_by_kind(false)
	var b4: Label = _hotbar_slots[4].get_child(0).get_node("Badge")
	var b5: Label = _hotbar_slots[5].get_child(0).get_node("Badge")
	b4.text = str(hp_cnt)
	b5.text = str(mp_cnt)
	_hotbar_slots[4].get_child(0).get_node("Icon").self_modulate = Color.WHITE if hp_cnt > 0 else Color(0.4, 0.4, 0.5, 0.5)
	_hotbar_slots[5].get_child(0).get_node("Icon").self_modulate = Color.WHITE if mp_cnt > 0 else Color(0.4, 0.4, 0.5, 0.5)

func _update_hotbar_states() -> void:
	if not is_instance_valid(player_ref) or _hotbar_slots.size() < 8: return
	# Highlight Parry slot while blocking
	var parry_active = player_ref.is_blocking
	_hotbar_slots[1].add_theme_stylebox_override("panel", SoulTheme.make_slot_style(
		SoulTheme.GOLD_BRIGHT if parry_active else SoulTheme.GOLD_DIM,
		Color(0.22, 0.18, 0.06, 0.96) if parry_active else SoulTheme.BG_SLOT,
		3 if parry_active else 2
	))
	# Show Whirlwind cooldown readout
	var ww_badge: Label = _hotbar_slots[2].get_child(0).get_node("Badge")
	if player_ref.whirlwind_cooldown_timer > 0.05:
		ww_badge.text = "%.1fs" % player_ref.whirlwind_cooldown_timer
		ww_badge.add_theme_color_override("font_color", Color(1.0, 0.72, 0.30))
	else:
		ww_badge.text = "Spin"
		ww_badge.add_theme_color_override("font_color", SoulTheme.TEXT_CREAM)

func _on_hp_changed(current: float, max_val: float) -> void:
	_hp_bar.max_value = max(1.0, max_val)
	_hp_bar.value = clampf(current, 0.0, max_val)
	_hp_lbl.text = "%d / %d" % [int(ceil(max(0.0, current))), int(round(max_val))]

func _on_mp_changed(current: float, max_val: float) -> void:
	_mp_bar.max_value = max(1.0, max_val)
	_mp_bar.value = clampf(current, 0.0, max_val)
	_mp_lbl.text = "%d / %d" % [int(round(max(0.0, current))), int(round(max_val))]

func _on_exp_changed(current: float, required: float) -> void:
	_xp_bar.max_value = max(1.0, required)
	_xp_bar.value = clampf(current, 0.0, required)

func _on_leveled_up(new_level: int) -> void:
	_level_lbl.text = str(new_level)

func _on_gold_changed(amount: int) -> void:
	_gold_lbl.text = "Gold: %d" % amount

func _on_talent_points_changed(unspent: int) -> void:
	_talent_prompt_btn.visible = unspent > 0
	_talent_prompt_btn.text = "[T] %d point%s to spend" % [unspent, "" if unspent == 1 else "s"]

func _on_loot_acquired(item: Resource, count: int) -> void:
	if not (item is ItemData): return
	var it := item as ItemData
	var r_col = ItemData.get_rarity_color(it.rarity)

	# Keep max 4 visible toasts
	while _toast_vbox.get_child_count() >= 4:
		var oldest = _toast_vbox.get_child(0)
		_toast_vbox.remove_child(oldest)
		oldest.queue_free()

	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(Color(0.05, 0.07, 0.14, 0.94), r_col, 2, 5, 7))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(hbox)

	var ic := TextureRect.new()
	ic.custom_minimum_size = Vector2(30, 30)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.texture = it.icon
	hbox.add_child(ic)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	hbox.add_child(vb)

	var t1 := Label.new()
	t1.text = it.name + (" x%d" % count if count > 1 else "")
	SoulTheme.style_label(t1, 12, r_col, 2)
	vb.add_child(t1)

	var t2 := Label.new()
	t2.text = "%s %s" % [ItemData.get_rarity_name(it.rarity), ItemData.get_slot_type_name(it.type)]
	SoulTheme.style_label(t2, 10, SoulTheme.TEXT_MUTED, 1)
	vb.add_child(t2)

	_toast_vbox.add_child(card)
	card.modulate.a = 0.0
	var tw := card.create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.18)
	tw.tween_interval(3.2)
	tw.tween_property(card, "modulate:a", 0.0, 0.45)
	tw.tween_callback(card.queue_free)

func _update_boss_bar() -> void:
	var bosses = get_tree().get_nodes_in_group("bosses")
	if bosses.is_empty() or not is_instance_valid(player_ref):
		_boss_box.visible = false
		return
	var b = bosses[0]
	if not is_instance_valid(b) or b.global_position.distance_to(player_ref.global_position) > 620.0:
		_boss_box.visible = false
		return
	_boss_box.visible = true
	var b_lvl = int(b.get("level")) if "level" in b else 10
	var b_hp = max(0.0, float(b.get("hp")))
	var b_max = max(1.0, float(b.get("max_hp")))
	_boss_name_lbl.text = "%s — Level %d" % [b.name, b_lvl]
	_boss_hp_bar.max_value = b_max
	_boss_hp_bar.value = b_hp
	_boss_hp_lbl.text = "%d / %d" % [int(ceil(b_hp)), int(round(b_max))]

func _update_objective_tracker() -> void:
	if not WorldManager or not is_instance_valid(player_ref):
		return
	var p_pos = player_ref.global_position
	var lines: Array[String] = []

	if WorldManager.portal_spawned and is_instance_valid(WorldManager.portal_instance):
		var diff = WorldManager.portal_instance.global_position - p_pos
		var steps = int(round(diff.length() / 16.0))
		lines.append("Extraction Portal Active")
		lines.append("%d steps %s" % [steps, _cardinal_dir(diff)])
	else:
		var k = WorldManager.session_killed_enemies.size()
		var r = WorldManager.session_visited_rooms.size()
		var e = WorldManager.defeated_elites_count
		lines.append("Hunt in the Deep Realms")
		lines.append("Slay 1 Elite (%d/1) or Clear (%d/8 foes, %d/8 rooms)" % [e, min(8, k), min(8, r)])

	if WorldManager.boss_arena_planned and not WorldManager.boss_defeated:
		lines.append("Boss Anomaly Detected on Minimap!")

	_objective_lbl.text = "\n".join(lines)

func _cardinal_dir(v: Vector2) -> String:
	if v.length() < 12.0: return "here"
	var ns = "north" if v.y < -24.0 else ("south" if v.y > 24.0 else "")
	var ew = "west" if v.x < -24.0 else ("east" if v.x > 24.0 else "")
	if ns != "" and ew != "": return ns + "-" + ew
	return ns if ns != "" else (ew if ew != "" else "nearby")

func _draw_minimap(canvas: Control) -> void:
	var sz := canvas.size
	var center := sz * 0.5
	canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.08, 0.14, 0.96))

	if not is_instance_valid(player_ref):
		return
	var p_pos := player_ref.global_position
	var scale_f := 26.0 / 256.0 # 26px per chunk -> shows ~5.5x5 chunks clearly

	# Draw visited rooms & active chunks
	if WorldManager:
		for r_pos in WorldManager.session_visited_rooms:
			var w_tl = Vector2(r_pos.x * 256.0, r_pos.y * 256.0)
			var d_tl = center + (w_tl - p_pos) * scale_f
			canvas.draw_rect(Rect2(d_tl + Vector2(1, 1), Vector2(24, 24)), Color(0.16, 0.23, 0.36, 0.85))
			canvas.draw_rect(Rect2(d_tl + Vector2(1, 1), Vector2(24, 24)), Color(0.32, 0.42, 0.62, 0.45), false, 1.0)

	#Loot / Potions / Gold
	for g in get_tree().get_nodes_in_group("gold"):
		var dp = center + (g.global_position - p_pos) * scale_f
		if Rect2(Vector2.ZERO, sz).has_point(dp):
			canvas.draw_circle(dp, 1.6, Color.GOLD)

	# Enemies & Elites
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e): continue
		var dp = center + (e.global_position - p_pos) * scale_f
		if Rect2(Vector2(3, 3), sz - Vector2(6, 6)).has_point(dp):
			if e.is_in_group("bosses"):
				canvas.draw_circle(dp, 4.5, Color(1.0, 0.78, 0.20))
			elif e.is_in_group("elites"):
				canvas.draw_circle(dp, 3.2, Color(1.0, 0.45, 0.15))
			else:
				canvas.draw_circle(dp, 2.0, Color(0.95, 0.24, 0.24))

	# Extraction Portal Marker (clamped to minimap border if distant!)
	if WorldManager and WorldManager.portal_spawned and is_instance_valid(WorldManager.portal_instance):
		var raw = center + (WorldManager.portal_instance.global_position - p_pos) * scale_f
		var clamped = Vector2(clampf(raw.x, 8.0, sz.x - 8.0), clampf(raw.y, 8.0, sz.y - 8.0))
		canvas.draw_circle(clamped, 4.2, Color.CYAN)
		canvas.draw_arc(clamped, 6.0, 0.0, TAU, 16, Color(0.4, 1.0, 1.0, 0.65), 1.2)

	# Player Arrow/Dot
	canvas.draw_circle(center, 3.2, Color.WHITE)
	canvas.draw_arc(center, 5.5, 0.0, TAU, 16, Color(1.0, 0.86, 0.36, 0.7), 1.2)
