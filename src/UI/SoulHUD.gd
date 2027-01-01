extends Control
class_name SoulHUD
## Full-screen Fantasy RPG HUD inspired by SOUL:
## - Top-Left: Gold-rimmed Hero Portrait + Level Badge, HP/Stamina/XP bars, Gold, [T] Talent Points prompt
## - Top-Center: Dynamic Boss Health Bar
## - Top-Right: Gold-rimmed Tactical Minimap, Objective Tracker
## - Bottom-Center: Loot and message feed, action bar (drag abilities to swap their keys), [I] and [T] buttons
## - Centered Modals: EquipmentModal ([I]/[C]/[Tab]), TalentTreeModal ([T]), Pause Menu ([Esc]), Safe Abandon ([R])

class MinimapCanvas extends Control:
	var hud: SoulHUD = null
	func _draw() -> void:
		if hud:
			hud._draw_minimap(self)

## One square on the action bar. Ability slots can be dragged onto each other to swap keys.
class HotbarSlot extends PanelContainer:
	var hud: SoulHUD = null
	var idx: int = -1
	var icon: TextureRect
	var key_tag: Label
	var badge: Label
	var _drop_hover := false

	func ability() -> String:
		return hud.player_ref.action_bar.slots[idx] if idx < ActionBar.KEYS.size() and is_instance_valid(hud.player_ref) else ""

	func paint(border: Color, bg: Color = SoulTheme.BG_SLOT, width: int = 2) -> void:
		if _drop_hover:
			border = Color(0.45, 0.95, 0.55)
			width = 3
		add_theme_stylebox_override("panel", SoulTheme.make_slot_style(border, bg, width))

	func _get_drag_data(_at: Vector2) -> Variant:
		if ability() == "" or ActionBar.info(ability()).is_empty():
			return null
		var ghost := TextureRect.new()
		ghost.texture = icon.texture
		ghost.size = Vector2(48, 48)
		ghost.position = Vector2(-24, -24)
		ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var holder := Control.new()
		holder.add_child(ghost)
		set_drag_preview(holder)
		return {"ability_slot": idx}

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		_drop_hover = data is Dictionary and data.has("ability_slot") and data["ability_slot"] != idx and ability() != ""
		return _drop_hover

	func _drop_data(_at: Vector2, data: Variant) -> void:
		_drop_hover = false
		hud.player_ref.action_bar.swap(int(data["ability_slot"]), idx)
		AudioManager.play("equip")

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_DRAG_END:
			_drop_hover = false

	func _make_custom_tooltip(for_text: String) -> Object:
		return SoulTheme.make_tooltip(for_text)

	func _gui_input(event: InputEvent) -> void:
		# On release, so that starting a drag does not set the ability off
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and Rect2(Vector2.ZERO, size).has_point(event.position):
			hud._on_hotbar_clicked(idx)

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
var _mp_name := ""
var _xp_bar: ProgressBar
var _gold_lbl: Label
var _ember_lbl: Label
var _talent_prompt_btn: Button

# Top-Center Boss Bar
var _boss_box: PanelContainer
var _boss_name_lbl: Label
var _boss_hp_bar: ProgressBar
var _boss_hp_lbl: Label

# Top-Right Minimap & Objective
var _minimap_canvas: MinimapCanvas
var _objective_lbl: Label

# Bottom Hotbar
var _hotbar_slots: Array[HotbarSlot] = []
var _bot_bar: PanelContainer
var _feed: MessageFeed
var _float_layer: Control

# Modal Backdrop & Windows
var _modal_backdrop: ColorRect
var _equip_modal: EquipmentModal
var _talent_modal: TalentTreeModal
var _pause_modal: PanelContainer
var _options_modal: OptionsPanel
var _touch: TouchControls
var _pause_texts: Dictionary = {} # Button -> its text with the key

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
	StatBus.loot_acquired.connect(func(item: Resource, count: int): _feed.add_loot(item, count))
	StatBus.spawn_text.connect(_on_spawn_text)
	StatBus.stats_updated.connect(func(_a,_d,_s,_x,_v,_w): _sync_player())

func _sync_player() -> void:
	if not is_inside_tree(): return
	if not is_instance_valid(player_ref):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player_ref = players[0]
			if player_ref.inventory and not player_ref.inventory.inventory_changed.is_connected(_on_player_inventory_changed):
				player_ref.inventory.inventory_changed.connect(_on_player_inventory_changed)
				player_ref.action_bar.changed.connect(_refresh_hotbar)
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
	_float_layer = Control.new()
	_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_float_layer)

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
	portrait_frame.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_INSET, SoulTheme.GOLD_BORDER, 2, 6, 4))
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
	portrait_avatar.position = Vector2(25.0, 33.0)
	portrait_avatar.scale = Vector2(2.0, 2.0)
	_portrait_vp.add_child(portrait_avatar)

	var lvl_pill := PanelContainer.new()
	lvl_pill.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	lvl_pill.offset_left = -26
	lvl_pill.offset_top = -20
	lvl_pill.offset_right = 2
	lvl_pill.offset_bottom = 2
	lvl_pill.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_SLOT, SoulTheme.GOLD_BORDER, 1, 4, 2))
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

	var ember_pill := PanelContainer.new()
	ember_pill.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_HUD_CARD, SoulTheme.GOLD_DIM, 1, 4, 5))
	ember_pill.tooltip_text = "Embers for the camp fire. They only count once you bring them home."
	meta_row.add_child(ember_pill)
	_ember_lbl = Label.new()
	SoulTheme.style_label(_ember_lbl, 13, SoulTheme.EMBER, 2)
	ember_pill.add_child(_ember_lbl)
	_on_embers_changed(WorldManager.embers)
	StatBus.embers_changed.connect(_on_embers_changed)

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

	# ── 3. TOP-RIGHT MINIMAP, OBJECTIVE TRACKER ──────────────────────────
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
	map_frame.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_HUD_CARD, SoulTheme.GOLD_BORDER, 2, 6, 4))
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

	# ── 4. MESSAGES ABOVE THE ACTION BAR ─────────────────────────────────
	add_child(InteractPrompt.new())
	_feed = MessageFeed.new()
	_feed.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_feed.offset_left = -400
	_feed.offset_right = 400
	_feed.offset_top = -360
	_feed.offset_bottom = -112
	add_child(_feed)

	_touch = TouchControls.new()
	_touch.changed.connect(_on_touch_changed)
	_touch.gear_wanted.connect(toggle_equipment)
	_touch.talents_wanted.connect(toggle_talents)
	_touch.menu_wanted.connect(toggle_pause)
	add_child(_touch)

	# ── 5. CENTERED MODAL BACKDROP & WINDOWS ─────────────────────────────
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.visible = false
	_modal_backdrop.color = SoulTheme.BACKDROP
	_modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_modal_backdrop)

	# ── 6. ACTION BAR, in front of the backdrop so it can be arranged while paused ──
	_bot_bar = PanelContainer.new()
	_bot_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_bot_bar.custom_minimum_size = Vector2(592, 82)
	_bot_bar.offset_left = -296
	_bot_bar.offset_top = -96
	_bot_bar.offset_right = 296
	_bot_bar.offset_bottom = -14
	_bot_bar.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_HUD_CARD, SoulTheme.GOLD_BORDER, 2, 6, 6))
	add_child(_bot_bar)
	var hb_row := HBoxContainer.new()
	hb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hb_row.add_theme_constant_override("separation", 6)
	_bot_bar.add_child(hb_row)
	_hotbar_slots.clear()
	for i in ActionBar.KEYS.size() + 2:
		if i == ActionBar.KEYS.size():
			hb_row.add_child(VSeparator.new())
		var slot := _create_hotbar_slot(i)
		hb_row.add_child(slot)
		_hotbar_slots.append(slot)
	_paint_window_slot(6, "I", "Gear", "ARMORS/ARMOR 4")
	_paint_window_slot(7, "T", "Talents", "SCROLLS/SCROLL 4")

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
	_options_modal = OptionsPanel.new()
	_options_modal.visible = false
	_options_modal.closed.connect(func():
		_options_modal.visible = false
		_pause_modal.visible = true)
	modal_center.add_child(_options_modal)
	_on_touch_changed()

## The buttons for the thumbs take the place of the action bar.
func _on_touch_changed() -> void:
	_bot_bar.visible = not TouchControls.on
	_feed.offset_bottom = -124.0 if TouchControls.on else -112.0
	for btn: Button in _pause_texts:
		btn.text = TouchControls.say(_pause_texts[btn])
	if is_instance_valid(player_ref) and player_ref.talents:
		_on_talent_points_changed(player_ref.talents.get_unspent_points())

func _create_hotbar_slot(idx: int) -> HotbarSlot:
	var box := HotbarSlot.new()
	box.hud = self
	box.idx = idx
	box.custom_minimum_size = Vector2(64, 66)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.paint(SoulTheme.GOLD_DIM)

	var inner := Control.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(inner)

	box.icon = TextureRect.new()
	box.icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.icon.offset_left = 12
	box.icon.offset_top = 12
	box.icon.offset_right = -12
	box.icon.offset_bottom = -14
	box.icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	box.icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(box.icon)

	box.key_tag = Label.new()
	box.key_tag.position = Vector2(4, 0)
	SoulTheme.style_label(box.key_tag, 12, SoulTheme.GOLD_BRIGHT, 4)
	inner.add_child(box.key_tag)

	box.badge = Label.new()
	box.badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	box.badge.offset_top = -17
	box.badge.offset_bottom = -1
	box.badge.clip_text = true
	box.badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SoulTheme.style_label(box.badge, 11, SoulTheme.TEXT_CREAM, 3)
	inner.add_child(box.badge)
	return box

func _paint_window_slot(idx: int, key: String, title: String, icon: String) -> void:
	_hotbar_slots[idx].key_tag.text = key
	_hotbar_slots[idx].badge.text = title
	_hotbar_slots[idx].icon.texture = load("res://src/Assets/INVENTORY ICONS/%s.png" % icon)

func _on_hotbar_clicked(idx: int) -> void:
	_sync_player()
	if idx == 6:
		toggle_equipment()
	elif idx == 7:
		toggle_talents()
	elif is_instance_valid(player_ref) and not get_tree().paused:
		match player_ref.action_bar.slots[idx]:
			"whirlwind": player_ref.perform_whirlwind()
			"health": player_ref.drink_potion(true)
			"stamina": player_ref.drink_potion(false)

func _build_pause_modal() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 0)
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
	SoulTheme.style_button(btn_resume, true, 17)
	btn_resume.pressed.connect(_close_all_modals)
	vbox.add_child(btn_resume)

	var btn_eq := Button.new()
	_pause_texts[btn_eq] = "Gear  [I]"
	SoulTheme.style_button(btn_eq, false, 17)
	btn_eq.pressed.connect(toggle_equipment)
	vbox.add_child(btn_eq)

	var btn_tal := Button.new()
	_pause_texts[btn_tal] = "Talents  [T]"
	SoulTheme.style_button(btn_tal, false, 17)
	btn_tal.pressed.connect(toggle_talents)
	vbox.add_child(btn_tal)

	var btn_options := Button.new()
	btn_options.text = "Options"
	SoulTheme.style_button(btn_options, false, 17)
	btn_options.pressed.connect(func():
		_pause_modal.visible = false
		_options_modal.visible = true)
	vbox.add_child(btn_options)

	var btn_leave := Button.new()
	btn_leave.text = "Save and Leave"
	SoulTheme.style_button(btn_leave, false, 17)
	btn_leave.pressed.connect(_leave_run)
	vbox.add_child(btn_leave)

	var btn_abandon := Button.new()
	btn_abandon.text = "Give Up (Loot Lost)"
	SoulTheme.style_button(btn_abandon, false, 17)
	btn_abandon.pressed.connect(_abandon_run_to_lobby)
	vbox.add_child(btn_abandon)

	return panel

## Redraws everything once the save has been applied to the hero.
func refresh_after_load() -> void:
	_sync_player()
	_refresh_unit_frame()
	_refresh_hotbar()

func toggle_equipment() -> void:
	_sync_player()
	_toggle_window(_equip_modal)

func toggle_talents() -> void:
	_sync_player()
	_toggle_window(_talent_modal)

func _toggle_window(window: Control) -> void:
	var open := not window.visible
	for w: Control in [_equip_modal, _talent_modal, _pause_modal, _options_modal]:
		w.visible = open and w == window
	_modal_backdrop.visible = open
	get_tree().paused = open
	AudioManager.play("ui_open" if open else "ui_close")
	if open:
		window.call("refresh_all")

func toggle_pause() -> void:
	if _equip_modal.visible or _talent_modal.visible or _options_modal.visible:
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
	_options_modal.visible = false
	_modal_backdrop.visible = false
	AudioManager.play("ui_close")
	get_tree().paused = false
	if StatBus:
		StatBus.hide_tooltip.emit()

func _on_spawn_text(pos: Vector2, val: String, color: Color, is_big: bool) -> void:
	if WorldManager.is_number_text(val):
		return # Damage numbers are drawn in the world
	_sync_player()
	if val.length() > 9:
		_feed.add_message(val, color)
	elif is_instance_valid(player_ref):
		var word := preload("res://src/UI/FloatingText.tscn").instantiate()
		_float_layer.add_child(word)
		word.setup_on_hud(player_ref, pos - Vector2(0, 8 * (_float_layer.get_child_count() - 1)), val, color, is_big)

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
						StatBus.spawn_text.emit(player_ref.global_position, "Press R again to abandon the run. All loot is lost!", Color.ORANGE, true)
				else:
					_abandon_confirm_pending = false
					_abandon_run_to_lobby()
				get_viewport().set_input_as_handled()

## The run waits on disk; "Continue" in the menu picks it up again.
func _leave_run() -> void:
	WorldManager.save_run()
	_close_all_modals()
	BulletManager.bullets.clear()
	WorldManager.leave_world()
	get_tree().change_scene_to_file("res://src/UI/StartScreen.tscn")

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
	if is_instance_valid(player_ref):
		player_ref.action_bar.pointer_on_ui = get_viewport().gui_is_dragging() or _bot_bar.visible and _bot_bar.get_global_rect().has_point(get_global_mouse_position())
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
	if not is_instance_valid(player_ref) or not player_ref.inventory:
		return
	var inv := player_ref.inventory
	for i in ActionBar.KEYS.size():
		var slot := _hotbar_slots[i]
		var ability := player_ref.action_bar.slots[i]
		var info := ActionBar.info(ability)
		if info.is_empty(): # His job has no use for it, but the key can take another
			var free: String = ActionBar.KEYS[i]["label"]
			slot.key_tag.text = free
			slot.badge.text = ""
			slot.icon.texture = null
			slot.tooltip_text = "Free [%s]\nDrag an ability here to put it on this key." % free
			continue
		if ability == "block" and inv.only_parries():
			info = info.merged(ActionBar.TWO_HAND_PARRY, true)
		var key: String = ActionBar.KEYS[i]["label"]
		slot.key_tag.text = key
		slot.badge.text = Job.short_special() if ability == "whirlwind" else info["name"]
		slot.badge.add_theme_color_override("font_color", SoulTheme.TEXT_CREAM)
		slot.icon.texture = load("res://src/Assets/INVENTORY ICONS/%s.png" % info["icon"])
		slot.icon.self_modulate = Color.WHITE
		if ability in ["whirlwind", "roll"]:
			var cost := player_ref.special_cost() if ability == "whirlwind" else player_ref.effective_dodge_cost
			if cost > 0.0:
				info = info.merged({"text": "%s\nCosts %d %s." % [info["text"], roundi(cost), Job.bar_name().to_lower()]}, true)
		if ability == "stamina" and Job.builds_up():
			info = info.merged({"text": "Drink a stamina potion from your bag. It gives you %s." % Job.bar_name().to_lower()}, true)
		slot.tooltip_text = "%s [%s]\n%s\nDrag it onto another slot to swap their keys." % [info["name"], key, info["text"]]
		match ability:
			"attack":
				if inv.equipment[0]:
					slot.icon.texture = inv.equipment[0].icon
			"block":
				# With both hands on the weapon, he guards with that
				var guard: ItemData = inv.active_shield() if inv.active_shield() else inv.equipment[0]
				if guard:
					slot.icon.texture = guard.icon
			"health", "stamina":
				var left := inv.count_consumables_by_kind(ability == "health")
				slot.badge.text = "x%d" % left
				slot.icon.self_modulate = Color.WHITE if left > 0 else Color(0.4, 0.4, 0.5, 0.5)

func _update_hotbar_states() -> void:
	if not is_instance_valid(player_ref): return
	for slot in _hotbar_slots:
		var ability := slot.ability()
		if ability == "block" and player_ref.is_blocking:
			slot.paint(SoulTheme.GOLD_BRIGHT, Color(0.22, 0.18, 0.06, 0.96), 3)
		else:
			slot.paint(SoulTheme.GOLD_DIM)
		if ability in ["whirlwind", "roll"]:
			var is_roll := ability == "roll"
			var wait := player_ref.roll_cooldown_timer if is_roll else player_ref.whirlwind_cooldown_timer
			var enough := player_ref.mp >= (player_ref.effective_dodge_cost if is_roll else player_ref.special_cost())
			slot.icon.self_modulate = Color.WHITE if enough and wait <= 0.05 else Color(0.45, 0.42, 0.45, 0.8)
			slot.badge.text = "%.1fs" % wait if wait > 0.05 else (str(ActionBar.info("roll")["name"]) if is_roll else Job.short_special())
			slot.badge.add_theme_color_override("font_color", Color(1.0, 0.72, 0.30) if wait > 0.05 else SoulTheme.TEXT_CREAM)

func _on_hp_changed(current: float, max_val: float) -> void:
	_hp_bar.max_value = max(1.0, max_val)
	_hp_bar.value = clampf(current, 0.0, max_val)
	_hp_lbl.text = "%d / %d" % [int(ceil(max(0.0, current))), int(round(max_val))]

func _on_mp_changed(current: float, max_val: float) -> void:
	if _mp_name != Job.bar_name(): # Another job may have taken over
		_mp_name = Job.bar_name()
		_mp_bar.add_theme_stylebox_override("fill", SoulTheme.make_bar_fill(Job.bar_color(), 3))
	_mp_bar.max_value = max(1.0, max_val)
	_mp_bar.value = clampf(current, 0.0, max_val)
	_mp_lbl.text = ("%s  " % _mp_name if Job.builds_up() else "") + "%d / %d" % [int(round(max(0.0, current))), int(round(max_val))]

func _on_exp_changed(current: float, required: float) -> void:
	_xp_bar.max_value = max(1.0, required)
	_xp_bar.value = clampf(current, 0.0, required)

func _on_leveled_up(new_level: int) -> void:
	_level_lbl.text = str(new_level)

func _on_gold_changed(amount: int) -> void:
	_gold_lbl.text = "Gold: %d" % amount

func _on_embers_changed(carried: int) -> void:
	_ember_lbl.text = "Embers: %d" % carried

func _on_talent_points_changed(unspent: int) -> void:
	_talent_prompt_btn.visible = unspent > 0
	_talent_prompt_btn.text = TouchControls.say("[T] %d point%s to spend" % [unspent, "" if unspent == 1 else "s"])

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

	if WorldManager.boss_arena_planned:
		lines.append("Slay the boss in its lair")
		lines.append(_way_to(WorldManager.lair_center() - p_pos))
	else:
		var left := WorldManager.rooms_to_lair()
		lines.append("Go deeper for a richer lair" if WorldManager.bosses_slain > 0 else "Find a lair")
		lines.append("Explore %d more room%s" % [left, "" if left == 1 else "s"])
	if is_instance_valid(WorldManager.portal_instance):
		lines.append("Way home: " + _way_to(WorldManager.portal_instance.global_position - p_pos))

	_objective_lbl.text = "\n".join(lines)

func _way_to(diff: Vector2) -> String:
	return "%d steps %s" % [roundi(diff.length() / 16.0), _cardinal_dir(diff)]

func _cardinal_dir(v: Vector2) -> String:
	if v.length() < 12.0: return "here"
	var ns = "north" if v.y < -24.0 else ("south" if v.y > 24.0 else "")
	var ew = "west" if v.x < -24.0 else ("east" if v.x > 24.0 else "")
	if ns != "" and ew != "": return ns + "-" + ew
	return ns if ns != "" else (ew if ew != "" else "nearby")

func _draw_minimap(canvas: Control) -> void:
	var sz := canvas.size
	var center := sz * 0.5
	canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.06, 0.055, 0.06))

	if not is_instance_valid(player_ref):
		return
	var p_pos := player_ref.global_position
	var scale_f := 26.0 / 256.0 # 26px per chunk -> shows ~5.5x5 chunks clearly

	# Draw visited rooms & active chunks
	if WorldManager:
		for r_pos in WorldManager.session_visited_rooms:
			var w_tl = Vector2(r_pos.x * 256.0, r_pos.y * 256.0)
			var d_tl = center + (w_tl - p_pos) * scale_f
			if not Rect2(Vector2(-26, -26), sz + Vector2(26, 26)).has_point(d_tl):
				continue
			var tint: Color = {
				DungeonLayout.Place.DUNGEON: Color(0.16, 0.23, 0.36, 0.85), DungeonLayout.Place.FIELDS: Color(0.20, 0.32, 0.18, 0.85),
				DungeonLayout.Place.TOWN: Color(0.38, 0.30, 0.22, 0.85),
			}[WorldManager.layout.place_of(r_pos)]
			canvas.draw_rect(Rect2(d_tl + Vector2(1, 1), Vector2(24, 24)), tint)
			canvas.draw_rect(Rect2(d_tl + Vector2(1, 1), Vector2(24, 24)), Color(tint.lightened(0.25), 0.45), false, 1.0)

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

	# The lair, on the border while it is further away
	if WorldManager.boss_arena_planned:
		var skull := (center + (WorldManager.lair_center() - p_pos) * scale_f).clamp(Vector2(9, 9), sz - Vector2(9, 9))
		canvas.draw_circle(skull, 5.0, SoulTheme.EMBER)
		canvas.draw_circle(skull, 2.2, Color(0.25, 0.03, 0.02))

	# Player Arrow/Dot
	canvas.draw_circle(center, 3.2, Color.WHITE)
	canvas.draw_arc(center, 5.5, 0.0, TAU, 16, Color(1.0, 0.86, 0.36, 0.7), 1.2)
