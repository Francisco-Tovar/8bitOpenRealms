extends PanelContainer
class_name EquipmentModal
## SOUL-style Equipment & Bag Window ([I] / [C])
## Left: 8-slot Character Paperdoll flanking Warrior/Knight portrait + 2-column Live Stats
## Right: 24-slot Bag Grid (8x3) + Sell Junk + Item Inspector & Comparison Card

signal closed

const LEFT_EQUIP_SLOTS := [
	{"idx": 5, "label": "Helm", "placeholder": "res://src/Assets/INVENTORY ICONS/HELMETS/HELMET 1.png"},
	{"idx": 1, "label": "Armor", "placeholder": "res://src/Assets/GreyIcons/armor.png"},
	{"idx": 2, "label": "Boots", "placeholder": "res://src/Assets/GreyIcons/boots.png"},
	{"idx": 7, "label": "Ring", "placeholder": "res://src/Assets/GreyIcons/ring.png"}
]

const RIGHT_EQUIP_SLOTS := [
	{"idx": 0, "label": "Weapon", "placeholder": "res://src/Assets/GreyIcons/dagger.png"},
	{"idx": 6, "label": "Shield", "placeholder": "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 1.png"},
	{"idx": 3, "label": "Talisman", "placeholder": "res://src/Assets/GreyIcons/scroll.png"},
	{"idx": 4, "label": "Trinket", "placeholder": "res://src/Assets/INVENTORY ICONS/STONES/STONE 2.png"}
]

var player_ref: PlayerBase = null
var _equip_buttons: Dictionary = {} # eq_idx -> PanelContainer
var _bag_buttons: Array[PanelContainer] = []
var _selected_is_equip: bool = false
var _selected_idx: int = -1

class SlotCell extends PanelContainer:
	var modal: EquipmentModal = null
	var is_equip: bool = false
	var slot_idx: int = -1

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if modal == null or not is_instance_valid(modal.player_ref) or not modal.player_ref.inventory:
			return null
		var inv: InventoryComponent = modal.player_ref.inventory
		var item: ItemData = null
		if is_equip:
			item = inv.equipment[slot_idx] if slot_idx >= 0 and slot_idx < inv.equipment.size() else null
		else:
			item = inv.bag[slot_idx]["item"] if slot_idx >= 0 and slot_idx < inv.bag.size() else null
		if item == null:
			return null
		var preview := Control.new()
		preview.custom_minimum_size = Vector2(48, 48)
		var p_icon := TextureRect.new()
		p_icon.texture = item.icon
		p_icon.custom_minimum_size = Vector2(48, 48)
		p_icon.position = Vector2(-24, -24)
		p_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		preview.add_child(p_icon)
		set_drag_preview(preview)
		return {"is_equip": is_equip, "idx": slot_idx, "item": item}

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		if not (data is Dictionary) or modal == null or not is_instance_valid(modal.player_ref) or not modal.player_ref.inventory:
			return false
		var from_eq: bool = bool(data.get("is_equip", false))
		var from_idx: int = int(data.get("idx", -1))
		var item: ItemData = data.get("item", null)
		if item == null or from_idx < 0:
			return false
		if from_eq == is_equip and from_idx == slot_idx:
			return false
		var inv: InventoryComponent = modal.player_ref.inventory
		var char_cls: String = StatBus.selected_character if (StatBus and StatBus.selected_character != "") else "Warrior"
		if not from_eq and not is_equip:
			return true
		if not from_eq and is_equip:
			return item.can_be_equipped_by(char_cls) and InventoryComponent.slot_index_for_type(item.type) == slot_idx
		if from_eq and not is_equip:
			var target_item: ItemData = inv.bag[slot_idx]["item"] if slot_idx >= 0 and slot_idx < inv.bag.size() else null
			if target_item == null:
				return true
			return target_item.can_be_equipped_by(char_cls) and InventoryComponent.slot_index_for_type(target_item.type) == from_idx
		return false

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		if not (data is Dictionary) or modal == null or not is_instance_valid(modal.player_ref) or not modal.player_ref.inventory:
			return
		var from_eq: bool = bool(data.get("is_equip", false))
		var from_idx: int = int(data.get("idx", -1))
		var inv: InventoryComponent = modal.player_ref.inventory
		var char_cls: String = StatBus.selected_character if (StatBus and StatBus.selected_character != "") else "Warrior"
		var ok: bool = false
		if not from_eq and not is_equip:
			inv.swap_bag_slots(from_idx, slot_idx)
			ok = true
		elif not from_eq and is_equip:
			ok = inv.equip_item_to_slot(from_idx, slot_idx, char_cls)
		elif from_eq and not is_equip:
			ok = inv.unequip_item_to_slot(from_idx, slot_idx)
		if ok:
			modal._selected_is_equip = is_equip
			modal._selected_idx = slot_idx
			modal.refresh_all()

class PreviewPedestal extends Node2D:
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, 30.0, Color(0.0, 0.0, 0.0, 0.42))
		draw_arc(Vector2.ZERO, 33.0, 0.0, TAU, 28, Color(0.95, 0.78, 0.34, 0.38), 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

var _preview_vpc: SubViewportContainer
var _preview_vp: SubViewport
var preview_avatar: WarriorAvatar
var _preview_combo: int = 0
var _portrait_caption: Label
var _bag_header_lbl: Label
var _gold_header_lbl: Label
var _stat_labels: Dictionary = {}

# Stat comparison weights for quick upgrade pips & verdicts
const STAT_ORDER := [
	{"key": "melee", "label": "Weapon Dmg", "is_pct": false},
	{"key": "ranged", "label": "Ranged Dmg", "is_pct": false},
	{"key": "att", "label": "Attack", "is_pct": false},
	{"key": "def", "label": "Armor", "is_pct": false},
	{"key": "max_hp", "label": "Max Health", "is_pct": false},
	{"key": "max_mp", "label": "Max Stamina", "is_pct": false},
	{"key": "vit", "label": "Vitality", "is_pct": false},
	{"key": "dex", "label": "Dexterity", "is_pct": false},
	{"key": "spd", "label": "Speed", "is_pct": false},
	{"key": "wis", "label": "Wisdom", "is_pct": false},
	{"key": "crit", "label": "Crit Chance", "is_pct": true},
	{"key": "block", "label": "Block / Parry", "is_pct": true}
]

# Inspector widgets
var _insp_icon: TextureRect
var _insp_title: Label
var _insp_sub: Label
var _insp_new_col: VBoxContainer
var _insp_new_header: Label
var _insp_stats_rt: RichTextLabel
var _insp_eq_col: PanelContainer
var _insp_eq_header: Label
var _insp_eq_icon: TextureRect
var _insp_eq_name: Label
var _insp_eq_stats_rt: RichTextLabel
var _btn_primary_action: Button
var _btn_sell_item: Button
var _btn_drop_item: Button

static func compute_item_power(item: ItemData) -> float:
	if item == null:
		return 0.0
	var p: float = 0.0
	p += float(item.base_melee_damage) * 2.2
	p += float(item.base_ranged_damage) * 1.4
	p += float(item.stats.get("att", 0.0)) * 2.5
	p += float(item.stats.get("def", 0.0)) * 2.4
	p += float(item.stats.get("max_hp", 0.0)) * 0.25
	p += float(item.stats.get("vit", 0.0)) * 2.0
	p += float(item.stats.get("dex", 0.0)) * 2.0
	p += float(item.stats.get("spd", 0.0)) * 1.6
	p += float(item.stats.get("wis", 0.0)) * 1.4
	p += float(item.stats.get("max_mp", 0.0)) * 0.15
	p += float(item.crit_bonus) * 160.0
	p += float(item.block_bonus) * 120.0
	return p

static func get_item_stat_value(item: ItemData, key: String) -> float:
	if item == null:
		return 0.0
	match key:
		"melee": return float(item.base_melee_damage)
		"ranged": return float(item.base_ranged_damage)
		"crit": return float(item.crit_bonus) * 100.0
		"block": return float(item.block_bonus) * 100.0
		_: return float(item.stats.get(key, 0.0))

static func format_delta_bbcode(diff: float, is_pct: bool) -> String:
	var rounded: int = int(round(diff))
	if rounded > 0:
		var suffix: String = "%" if is_pct else ""
		return " [color=#4cff7a](+%d%s ▲)[/color]" % [rounded, suffix]
	elif rounded < 0:
		var suffix: String = "%" if is_pct else ""
		return " [color=#ff5c5c](%d%s ▼)[/color]" % [rounded, suffix]
	return " [color=#8c96ad](=)[/color]"

static func get_compare_verdict(new_item: ItemData, eq_item: ItemData) -> Dictionary:
	if eq_item == null:
		return {"text": "★ EMPTY SLOT", "color": Color(0.27, 0.91, 0.44), "bg": Color(0.08, 0.24, 0.14, 0.96), "pip": "▲", "kind": "upgrade"}
	var new_p: float = compute_item_power(new_item)
	var eq_p: float = compute_item_power(eq_item)
	var diff: float = new_p - eq_p
	if diff > 1.5:
		return {"text": "▲ UPGRADE", "color": Color(0.27, 0.91, 0.44), "bg": Color(0.08, 0.24, 0.14, 0.96), "pip": "▲", "kind": "upgrade"}
	elif diff < -1.5:
		return {"text": "▼ DOWNGRADE", "color": Color(1.0, 0.36, 0.36), "bg": Color(0.28, 0.08, 0.10, 0.96), "pip": "▼", "kind": "downgrade"}
	return {"text": "◆ SIDEGRADE", "color": Color(0.96, 0.72, 0.25), "bg": Color(0.24, 0.18, 0.06, 0.96), "pip": "◆", "kind": "sidegrade"}

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(960, 560)
	add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_WINDOW, SoulTheme.GOLD_BORDER, 2, 6, 16))
	_build_layout()
	if StatBus:
		StatBus.stats_updated.connect(func(_a,_d,_s,_x,_v,_w): refresh_all())
		StatBus.gold_changed.connect(func(_g): refresh_all())

func bind_player(p: PlayerBase) -> void:
	if player_ref == p and is_instance_valid(player_ref):
		refresh_all()
		return
	player_ref = p
	if is_instance_valid(player_ref) and player_ref.inventory:
		if not player_ref.inventory.inventory_changed.is_connected(refresh_all):
			player_ref.inventory.inventory_changed.connect(refresh_all)
	refresh_all()

func _build_layout() -> void:
	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	add_child(root_vbox)

	# ── Header Row ───────────────────────────────────────────────────────
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header)

	var title := Label.new()
	title.text = "Equipment & Inventory"
	SoulTheme.style_label(title, 20, SoulTheme.GOLD_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_gold_header_lbl = Label.new()
	_gold_header_lbl.text = "Gold: 0"
	SoulTheme.style_label(_gold_header_lbl, 15, Color(1.0, 0.84, 0.28))
	header.add_child(_gold_header_lbl)

	var sell_junk_btn := Button.new()
	sell_junk_btn.text = "Sell Common Gear"
	SoulTheme.style_button(sell_junk_btn, false, 13)
	sell_junk_btn.pressed.connect(_on_sell_junk_pressed)
	header.add_child(sell_junk_btn)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(34, 30)
	SoulTheme.style_button(close_btn, true, 14)
	close_btn.pressed.connect(func(): closed.emit())
	header.add_child(close_btn)

	# ── Main Body Split (Left Paperdoll + Stats | Right Bag + Inspector) ─
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(body)

	# LEFT COLUMN
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(360, 0)
	left_panel.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_INSET, SoulTheme.SLATE_BORDER, 1, 5, 12))
	body.add_child(left_panel)

	var left_vbox := VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 12)
	left_panel.add_child(left_vbox)

	var paperdoll_row := HBoxContainer.new()
	paperdoll_row.alignment = BoxContainer.ALIGNMENT_CENTER
	paperdoll_row.add_theme_constant_override("separation", 12)
	left_vbox.add_child(paperdoll_row)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 8)
	paperdoll_row.add_child(left_col)
	for entry in LEFT_EQUIP_SLOTS:
		var slot_box = _create_slot_cell(true, int(entry["idx"]), str(entry["label"]), str(entry["placeholder"]))
		left_col.add_child(slot_box)
		_equip_buttons[int(entry["idx"])] = slot_box

	# Central Live Hero Paperdoll Preview Card (140x170 SubViewport with 3.5x WarriorAvatar)
	var portrait_card := PanelContainer.new()
	portrait_card.custom_minimum_size = Vector2(158, 252)
	portrait_card.tooltip_text = "Click to preview weapon swing"
	portrait_card.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(Color(0.09, 0.08, 0.18, 0.98), SoulTheme.GOLD_DIM, 2, 5, 8))
	paperdoll_row.add_child(portrait_card)

	var p_vbox := VBoxContainer.new()
	p_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	p_vbox.add_theme_constant_override("separation", 6)
	portrait_card.add_child(p_vbox)

	_preview_vpc = SubViewportContainer.new()
	_preview_vpc.name = "PaperdollViewportContainer"
	_preview_vpc.custom_minimum_size = Vector2(140, 170)
	_preview_vpc.stretch = true
	_preview_vpc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_preview_vpc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview_vpc.mouse_filter = Control.MOUSE_FILTER_PASS
	p_vbox.add_child(_preview_vpc)

	_preview_vp = SubViewport.new()
	_preview_vp.name = "PaperdollViewport"
	_preview_vp.size = Vector2i(140, 170)
	_preview_vp.transparent_bg = true
	_preview_vp.handle_input_locally = false
	_preview_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_preview_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_preview_vpc.add_child(_preview_vp)

	var pedestal := PreviewPedestal.new()
	pedestal.position = Vector2(70.0, 136.0)
	_preview_vp.add_child(pedestal)

	preview_avatar = WarriorAvatar.new()
	preview_avatar.name = "PreviewWarriorAvatar"
	preview_avatar.position = Vector2(70.0, 92.0)
	preview_avatar.scale = Vector2(3.5, 3.5)
	_preview_vp.add_child(preview_avatar)

	portrait_card.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if is_instance_valid(preview_avatar):
				_preview_combo = (_preview_combo + 1) % 3
				preview_avatar.play_attack(_preview_combo, 0.24)
	)

	_portrait_caption = Label.new()
	_portrait_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SoulTheme.style_label(_portrait_caption, 14, SoulTheme.GOLD_BRIGHT)
	p_vbox.add_child(_portrait_caption)

	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 8)
	paperdoll_row.add_child(right_col)
	for entry in RIGHT_EQUIP_SLOTS:
		var slot_box = _create_slot_cell(true, int(entry["idx"]), str(entry["label"]), str(entry["placeholder"]))
		right_col.add_child(slot_box)
		_equip_buttons[int(entry["idx"])] = slot_box

	# Stats Grid beneath Paperdoll
	var stats_box := PanelContainer.new()
	stats_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stats_box.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(Color(0.04, 0.06, 0.12, 0.95), SoulTheme.SLATE_BORDER, 1, 4, 10))
	left_vbox.add_child(stats_box)

	var stats_grid := GridContainer.new()
	stats_grid.columns = 2
	stats_grid.add_theme_constant_override("h_separation", 18)
	stats_grid.add_theme_constant_override("v_separation", 6)
	stats_box.add_child(stats_grid)

	for key in ["hp", "mp", "melee", "def", "crit", "tempo", "speed", "block"]:
		var lbl := RichTextLabel.new()
		lbl.bbcode_enabled = true
		lbl.fit_content = true
		lbl.scroll_active = false
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("normal_font_size", 13)
		lbl.add_theme_color_override("default_color", SoulTheme.TEXT_CREAM)
		stats_grid.add_child(lbl)
		_stat_labels[key] = lbl

	# RIGHT COLUMN (Bag 8x3 + Item Detail Inspector)
	var right_vbox := VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vbox.add_theme_constant_override("separation", 12)
	body.add_child(right_vbox)

	var bag_panel := PanelContainer.new()
	bag_panel.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_INSET, SoulTheme.SLATE_BORDER, 1, 5, 12))
	right_vbox.add_child(bag_panel)

	var bag_vbox := VBoxContainer.new()
	bag_vbox.add_theme_constant_override("separation", 8)
	bag_panel.add_child(bag_vbox)

	var bag_top := HBoxContainer.new()
	bag_vbox.add_child(bag_top)
	_bag_header_lbl = Label.new()
	_bag_header_lbl.text = "Bag (0 / 24)"
	_bag_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SoulTheme.style_label(_bag_header_lbl, 14, SoulTheme.TEXT_CREAM)
	bag_top.add_child(_bag_header_lbl)

	var bag_hint := Label.new()
	bag_hint.text = "Drag to Move/Equip · Click to Inspect · Right-Click / Double-Click to Quick-Equip or Use"
	SoulTheme.style_label(bag_hint, 12, SoulTheme.TEXT_MUTED, 1)
	bag_top.add_child(bag_hint)

	var bag_grid := GridContainer.new()
	bag_grid.columns = 8
	bag_grid.add_theme_constant_override("h_separation", 8)
	bag_grid.add_theme_constant_override("v_separation", 8)
	bag_vbox.add_child(bag_grid)

	_bag_buttons.clear()
	for i in range(InventoryComponent.BAG_SIZE):
		var cell = _create_slot_cell(false, i, "", "")
		bag_grid.add_child(cell)
		_bag_buttons.append(cell)

	# Bottom-Right Item Detail & Comparison Card
	var insp_panel := PanelContainer.new()
	insp_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	insp_panel.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(Color(0.045, 0.068, 0.135, 0.98), SoulTheme.GOLD_DIM, 1, 5, 12))
	right_vbox.add_child(insp_panel)

	var insp_hbox := HBoxContainer.new()
	insp_hbox.add_theme_constant_override("separation", 14)
	insp_panel.add_child(insp_hbox)

	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(68, 68)
	icon_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon_frame.add_theme_stylebox_override("panel", SoulTheme.make_slot_style(SoulTheme.GOLD_DIM))
	insp_hbox.add_child(icon_frame)

	_insp_icon = TextureRect.new()
	_insp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_insp_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_frame.add_child(_insp_icon)

	var insp_mid := VBoxContainer.new()
	insp_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_mid.add_theme_constant_override("separation", 4)
	insp_hbox.add_child(insp_mid)

	_insp_title = Label.new()
	_insp_title.text = "Select an item to inspect"
	_insp_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SoulTheme.style_label(_insp_title, 15, SoulTheme.GOLD_BRIGHT)
	insp_mid.add_child(_insp_title)

	_insp_sub = Label.new()
	_insp_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SoulTheme.style_label(_insp_sub, 11, SoulTheme.TEXT_MUTED, 1)
	insp_mid.add_child(_insp_sub)

	var stat_cols := HBoxContainer.new()
	stat_cols.add_theme_constant_override("separation", 12)
	stat_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	insp_mid.add_child(stat_cols)

	# Left column: SELECTED (NEW) with inline colored deltas
	_insp_new_col = VBoxContainer.new()
	_insp_new_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_new_col.add_theme_constant_override("separation", 2)
	stat_cols.add_child(_insp_new_col)

	_insp_new_header = Label.new()
	_insp_new_header.text = "SELECTED (NEW)"
	SoulTheme.style_label(_insp_new_header, 10, SoulTheme.GOLD_BRIGHT, 1)
	_insp_new_col.add_child(_insp_new_header)

	_insp_stats_rt = RichTextLabel.new()
	_insp_stats_rt.bbcode_enabled = true
	_insp_stats_rt.fit_content = true
	_insp_stats_rt.scroll_active = false
	_insp_stats_rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_stats_rt.add_theme_font_size_override("normal_font_size", 12)
	_insp_stats_rt.add_theme_color_override("default_color", SoulTheme.TEXT_CREAM)
	_insp_new_col.add_child(_insp_stats_rt)

	# Right column: CURRENTLY EQUIPPED card
	_insp_eq_col = PanelContainer.new()
	_insp_eq_col.visible = false
	_insp_eq_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_eq_col.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(Color(0.06, 0.09, 0.17, 0.94), SoulTheme.SLATE_BORDER, 1, 4, 6))
	stat_cols.add_child(_insp_eq_col)

	var eq_vbox := VBoxContainer.new()
	eq_vbox.add_theme_constant_override("separation", 3)
	_insp_eq_col.add_child(eq_vbox)

	_insp_eq_header = Label.new()
	_insp_eq_header.text = "CURRENTLY EQUIPPED"
	SoulTheme.style_label(_insp_eq_header, 10, SoulTheme.TEXT_MUTED, 1)
	eq_vbox.add_child(_insp_eq_header)

	var eq_item_row := HBoxContainer.new()
	eq_item_row.add_theme_constant_override("separation", 6)
	eq_vbox.add_child(eq_item_row)

	var eq_icon_frame := PanelContainer.new()
	eq_icon_frame.custom_minimum_size = Vector2(36, 36)
	eq_icon_frame.add_theme_stylebox_override("panel", SoulTheme.make_slot_style(SoulTheme.SLATE_BORDER, SoulTheme.BG_SLOT, 1))
	eq_item_row.add_child(eq_icon_frame)

	_insp_eq_icon = TextureRect.new()
	_insp_eq_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insp_eq_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_insp_eq_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	eq_icon_frame.add_child(_insp_eq_icon)

	_insp_eq_name = Label.new()
	_insp_eq_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_eq_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SoulTheme.style_label(_insp_eq_name, 11, SoulTheme.TEXT_CREAM, 1)
	eq_item_row.add_child(_insp_eq_name)

	_insp_eq_stats_rt = RichTextLabel.new()
	_insp_eq_stats_rt.bbcode_enabled = true
	_insp_eq_stats_rt.fit_content = true
	_insp_eq_stats_rt.scroll_active = false
	_insp_eq_stats_rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_eq_stats_rt.add_theme_font_size_override("normal_font_size", 11)
	_insp_eq_stats_rt.add_theme_color_override("default_color", Color(0.76, 0.82, 0.94))
	eq_vbox.add_child(_insp_eq_stats_rt)

	var act_col := VBoxContainer.new()
	act_col.custom_minimum_size = Vector2(126, 0)
	act_col.add_theme_constant_override("separation", 6)
	insp_hbox.add_child(act_col)

	_btn_primary_action = Button.new()
	_btn_primary_action.text = "Equip"
	SoulTheme.style_button(_btn_primary_action, true, 13)
	_btn_primary_action.pressed.connect(_on_inspector_primary)
	act_col.add_child(_btn_primary_action)

	_btn_sell_item = Button.new()
	_btn_sell_item.text = "Sell"
	SoulTheme.style_button(_btn_sell_item, false, 12)
	_btn_sell_item.pressed.connect(_on_inspector_sell)
	act_col.add_child(_btn_sell_item)

	_btn_drop_item = Button.new()
	_btn_drop_item.text = "Drop"
	SoulTheme.style_button(_btn_drop_item, false, 12)
	_btn_drop_item.pressed.connect(_on_inspector_drop)
	act_col.add_child(_btn_drop_item)

func _create_slot_cell(is_equip: bool, idx: int, caption: String, placeholder_path: String) -> PanelContainer:
	var cell := SlotCell.new()
	cell.modal = self
	cell.is_equip = is_equip
	cell.slot_idx = idx
	cell.custom_minimum_size = Vector2(56, 56) if not is_equip else Vector2(60, 58)
	cell.mouse_filter = Control.MOUSE_FILTER_STOP
	cell.add_theme_stylebox_override("panel", SoulTheme.make_slot_style())
	cell.set_meta("placeholder_path", placeholder_path)
	cell.set_meta("caption", caption)
	if is_equip:
		cell.set_meta("slot_idx", idx)

	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(overlay)

	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 4
	icon.offset_top = 4
	icon.offset_right = -4
	icon.offset_bottom = -4
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(icon)

	var cap_lbl := Label.new()
	cap_lbl.name = "SlotTag"
	cap_lbl.text = caption
	cap_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	cap_lbl.position = Vector2(3, 1)
	cap_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SoulTheme.style_label(cap_lbl, 9, Color(0.62, 0.68, 0.82, 0.85), 1)
	cap_lbl.visible = caption != ""
	overlay.add_child(cap_lbl)

	var cnt_lbl := Label.new()
	cnt_lbl.name = "CountLabel"
	cnt_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cnt_lbl.offset_left = -26
	cnt_lbl.offset_top = -18
	cnt_lbl.offset_right = -3
	cnt_lbl.offset_bottom = -1
	cnt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cnt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SoulTheme.style_label(cnt_lbl, 12, Color.WHITE, 2)
	cnt_lbl.visible = false
	overlay.add_child(cnt_lbl)

	if not is_equip:
		var pip_lbl := Label.new()
		pip_lbl.name = "UpgradePip"
		pip_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		pip_lbl.offset_left = -18
		pip_lbl.offset_top = 0
		pip_lbl.offset_right = -2
		pip_lbl.offset_bottom = 16
		pip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		SoulTheme.style_label(pip_lbl, 11, Color(0.27, 0.91, 0.44), 2)
		pip_lbl.visible = false
		overlay.add_child(pip_lbl)
	else:
		var vis_btn := Button.new()
		vis_btn.name = "VisToggleBtn"
		vis_btn.text = "◉"
		vis_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		vis_btn.offset_left = -18
		vis_btn.offset_top = -18
		vis_btn.offset_right = 0
		vis_btn.offset_bottom = 0
		vis_btn.focus_mode = Control.FOCUS_NONE
		vis_btn.mouse_filter = Control.MOUSE_FILTER_STOP
		vis_btn.tooltip_text = "Hide / Show item on character (stats still apply)"
		vis_btn.add_theme_font_size_override("font_size", 10)
		vis_btn.pressed.connect(func():
			if is_instance_valid(player_ref) and player_ref.inventory:
				player_ref.inventory.toggle_slot_visibility(idx)
				refresh_all()
		)
		overlay.add_child(vis_btn)

	cell.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				_select_slot(is_equip, idx)
				if event.double_click:
					_activate_slot(is_equip, idx)
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				_select_slot(is_equip, idx)
				_activate_slot(is_equip, idx)
	)
	return cell

func _select_slot(is_equip: bool, idx: int) -> void:
	_selected_is_equip = is_equip
	_selected_idx = idx
	refresh_all()

func _activate_slot(is_equip: bool, idx: int) -> void:
	if not is_instance_valid(player_ref) or not player_ref.inventory: return
	var inv := player_ref.inventory
	var char_cls = StatBus.selected_character if (StatBus and StatBus.selected_character != "") else "Warrior"
	if is_equip:
		inv.unequip_item(idx)
	else:
		var item: ItemData = inv.bag[idx]["item"]
		if not item: return
		if item.type == ItemData.ItemType.CONSUMABLE:
			inv.use_item(idx, player_ref)
		else:
			inv.equip_item(idx, char_cls)
	refresh_all()

func refresh_all() -> void:
	if not is_inside_tree(): return
	if not is_instance_valid(player_ref):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player_ref = players[0]
	if not is_instance_valid(player_ref) or not player_ref.inventory:
		return

	var inv := player_ref.inventory
	var char_cls: String = "Warrior"
	_gold_header_lbl.text = "Gold: %d" % player_ref.gold
	_bag_header_lbl.text = "Bag (%d / %d)" % [inv.get_used_bag_count(), InventoryComponent.BAG_SIZE]
	_portrait_caption.text = "Lv.%d %s" % [player_ref.level, char_cls]

	if is_instance_valid(preview_avatar):
		preview_avatar.apply_equipment(inv)

	# Update Equipment Cells
	for eq_idx in _equip_buttons.keys():
		var cell: PanelContainer = _equip_buttons[eq_idx]
		var item: ItemData = inv.equipment[eq_idx] if eq_idx < inv.equipment.size() else null
		var is_sel = (_selected_is_equip and _selected_idx == eq_idx)
		_populate_cell(cell, item, 1, is_sel)

	# Update Bag Cells
	for i in range(_bag_buttons.size()):
		var cell: PanelContainer = _bag_buttons[i]
		var entry = inv.bag[i]
		var is_sel = (not _selected_is_equip and _selected_idx == i)
		_populate_cell(cell, entry["item"], int(entry["count"]), is_sel)

	# Update Stats Grid (with live projected diff tags when a bag gear item is selected!)
	var sel_item: ItemData = _get_selected_item()
	var cmp_eq: ItemData = null
	var has_projection: bool = false
	if not _selected_is_equip and sel_item != null:
		var proj_slot: int = InventoryComponent.slot_index_for_type(sel_item.type)
		if proj_slot != -1:
			cmp_eq = inv.equipment[proj_slot]
			has_projection = true

	var d_hp: float = 0.0
	var d_mp: float = 0.0
	var d_melee: float = 0.0
	var d_def: float = 0.0
	var d_crit: float = 0.0
	var d_dex: float = 0.0
	var d_spd: float = 0.0
	var d_block: float = 0.0
	if has_projection:
		d_hp = get_item_stat_value(sel_item, "max_hp") - get_item_stat_value(cmp_eq, "max_hp")
		d_mp = get_item_stat_value(sel_item, "max_mp") - get_item_stat_value(cmp_eq, "max_mp")
		var d_att: float = get_item_stat_value(sel_item, "att") - get_item_stat_value(cmp_eq, "att")
		d_melee = (get_item_stat_value(sel_item, "melee") - get_item_stat_value(cmp_eq, "melee")) + d_att * 0.65
		d_def = get_item_stat_value(sel_item, "def") - get_item_stat_value(cmp_eq, "def")
		d_crit = get_item_stat_value(sel_item, "crit") - get_item_stat_value(cmp_eq, "crit")
		d_dex = get_item_stat_value(sel_item, "dex") - get_item_stat_value(cmp_eq, "dex")
		d_spd = get_item_stat_value(sel_item, "spd") - get_item_stat_value(cmp_eq, "spd")
		d_block = get_item_stat_value(sel_item, "block") - get_item_stat_value(cmp_eq, "block")

	var cur_ap: int = int(round(player_ref.base_melee_damage + player_ref.att * 0.65))
	var cur_crit: int = int(round(player_ref.total_crit_chance * 100.0))
	var cur_tempo: int = int(round((player_ref.atk_speed_mult - 1.0) * 100.0))
	var cur_spd: int = int(55 + player_ref.spd * 5)
	var cur_blk: int = int(round(player_ref.block_mitigation * 100.0))

	_stat_labels["hp"].text = "Health: %d / %d%s" % [int(ceil(player_ref.hp)), int(player_ref.max_hp), _proj_tag(d_hp, false)]
	_stat_labels["mp"].text = "Stamina: %d / %d%s" % [int(player_ref.mp), int(player_ref.max_mp), _proj_tag(d_mp, false)]
	_stat_labels["melee"].text = "Attack Power: %d%s" % [cur_ap, _proj_tag(d_melee, false)]
	_stat_labels["def"].text = "Armor (DEF): %d%s" % [player_ref.def, _proj_tag(d_def, false)]
	_stat_labels["crit"].text = "Crit Chance: %d%% (x%.2f)%s" % [cur_crit, player_ref.total_crit_damage, _proj_tag(d_crit, true)]
	_stat_labels["tempo"].text = "Atk Tempo: +%d%% (DEX %d)%s" % [cur_tempo, player_ref.dex, _proj_tag(d_dex, false)]
	_stat_labels["speed"].text = "Move Speed: %d (SPD %d)%s" % [cur_spd, player_ref.spd, _proj_tag(d_spd * 5.0, false)]
	_stat_labels["block"].text = "Shield Ward: %d%%%s" % [cur_blk, _proj_tag(d_block, true)]

	_refresh_inspector()

static func _proj_tag(diff: float, is_pct: bool) -> String:
	var r: int = int(round(diff))
	if r == 0:
		return ""
	var s: String = "%" if is_pct else ""
	if r > 0:
		return " [color=#4cff7a][+%d%s ▲][/color]" % [r, s]
	return " [color=#ff5c5c][%d%s ▼][/color]" % [r, s]

func _populate_cell(cell: PanelContainer, item: ItemData, count: int, is_selected: bool) -> void:
	var inner: Control = cell.get_child(0)
	var icon: TextureRect = inner.get_node("Icon")
	var cnt_lbl: Label = inner.get_node("CountLabel")
	var tag_lbl: Label = inner.get_node("SlotTag")
	var pip_lbl: Label = inner.get_node_or_null("UpgradePip")
	var vis_btn: Button = inner.get_node_or_null("VisToggleBtn")
	var is_slot_hidden: bool = false
	if vis_btn != null and is_instance_valid(player_ref) and player_ref.inventory:
		var s_idx: int = int(cell.get_meta("slot_idx", -1))
		is_slot_hidden = player_ref.inventory.is_slot_hidden(s_idx)
		if is_slot_hidden:
			vis_btn.text = "✕"
			vis_btn.add_theme_color_override("font_color", Color(1.0, 0.42, 0.42))
			var sb_hid := StyleBoxFlat.new()
			sb_hid.bg_color = Color(0.28, 0.08, 0.10, 0.92)
			sb_hid.border_color = Color(0.85, 0.30, 0.30, 0.85)
			sb_hid.set_border_width_all(1)
			sb_hid.set_corner_radius_all(3)
			sb_hid.set_content_margin_all(0)
			vis_btn.add_theme_stylebox_override("normal", sb_hid)
			vis_btn.add_theme_stylebox_override("hover", sb_hid)
			vis_btn.add_theme_stylebox_override("pressed", sb_hid)
		else:
			vis_btn.text = "◉"
			vis_btn.add_theme_color_override("font_color", Color(0.91, 0.84, 0.60))
			var sb_vis := StyleBoxFlat.new()
			sb_vis.bg_color = Color(0.06, 0.09, 0.18, 0.90)
			sb_vis.border_color = Color(0.55, 0.48, 0.30, 0.75)
			sb_vis.set_border_width_all(1)
			sb_vis.set_corner_radius_all(3)
			sb_vis.set_content_margin_all(0)
			vis_btn.add_theme_stylebox_override("normal", sb_vis)
			vis_btn.add_theme_stylebox_override("hover", sb_vis)
			vis_btn.add_theme_stylebox_override("pressed", sb_vis)

	if item:
		icon.texture = item.icon
		icon.self_modulate = Color(1.0, 1.0, 1.0, 0.55 if is_slot_hidden else 1.0)
		tag_lbl.visible = false
		cnt_lbl.visible = count > 1
		cnt_lbl.text = str(count)
		var r_col: Color = ItemData.get_rarity_color(item.rarity)
		var brd: Color = SoulTheme.GOLD_BRIGHT if is_selected else r_col
		var bg: Color = SoulTheme.BG_SLOT_HOVER if is_selected else Color(r_col.r * 0.14, r_col.g * 0.14, r_col.b * 0.18, 0.95)
		cell.add_theme_stylebox_override("panel", SoulTheme.make_slot_style(brd, bg, 3 if is_selected else 2))

		if pip_lbl != null:
			var eq_slot: int = InventoryComponent.slot_index_for_type(item.type)
			if eq_slot != -1 and is_instance_valid(player_ref) and player_ref.inventory:
				var cur_eq: ItemData = player_ref.inventory.equipment[eq_slot]
				var verdict: Dictionary = get_compare_verdict(item, cur_eq)
				pip_lbl.text = str(verdict["pip"])
				pip_lbl.add_theme_color_override("font_color", verdict["color"])
				pip_lbl.visible = true
			else:
				pip_lbl.visible = false
	else:
		var ph: String = str(cell.get_meta("placeholder_path", ""))
		icon.texture = load(ph) if (ph != "" and ResourceLoader.exists(ph)) else null
		icon.self_modulate = Color(0.65, 0.72, 0.88, 0.25)
		tag_lbl.visible = str(cell.get_meta("caption", "")) != ""
		cnt_lbl.visible = false
		if pip_lbl != null:
			pip_lbl.visible = false
		var brd: Color = SoulTheme.GOLD_BRIGHT if is_selected else SoulTheme.SLATE_BORDER
		cell.add_theme_stylebox_override("panel", SoulTheme.make_slot_style(brd, SoulTheme.BG_SLOT, 2 if is_selected else 1))

func _get_selected_item() -> ItemData:
	if not is_instance_valid(player_ref) or not player_ref.inventory or _selected_idx < 0:
		return null
	var inv := player_ref.inventory
	if _selected_is_equip:
		return inv.equipment[_selected_idx] if _selected_idx < inv.equipment.size() else null
	else:
		return inv.bag[_selected_idx]["item"] if _selected_idx < inv.bag.size() else null

func _refresh_inspector() -> void:
	var item := _get_selected_item()
	if not item:
		_insp_icon.texture = null
		_insp_title.text = "Select any Gear or Bag Slot"
		_insp_title.add_theme_color_override("font_color", SoulTheme.TEXT_MUTED)
		_insp_sub.text = "Enemies, Elites, and Bosses drop procedural gear with rolled affixes."
		_insp_new_header.visible = false
		_insp_stats_rt.text = ""
		_insp_eq_col.visible = false
		_btn_primary_action.disabled = true
		_btn_sell_item.disabled = true
		_btn_drop_item.disabled = true
		return

	_insp_icon.texture = item.icon
	var r_col: Color = ItemData.get_rarity_color(item.rarity)
	_insp_title.text = item.name
	_insp_title.add_theme_color_override("font_color", r_col)
	_insp_sub.text = "%s %s · %s" % [ItemData.get_rarity_name(item.rarity), ItemData.get_slot_type_name(item.type), item.description]

	var eq_slot: int = InventoryComponent.slot_index_for_type(item.type)
	var is_comparing: bool = (not _selected_is_equip) and (eq_slot != -1) and is_instance_valid(player_ref) and (player_ref.inventory != null)
	var cur_eq: ItemData = player_ref.inventory.equipment[eq_slot] if is_comparing else null

	# Build left column lines (SELECTED / NEW)
	var new_lines: Array[String] = []
	if item.type == ItemData.ItemType.CONSUMABLE:
		if "health_potion_large" in item.id: new_lines.append("[color=#7cf592]+50% Max HP (min 45)[/color]")
		elif "health_potion" in item.id: new_lines.append("[color=#7cf592]+25% Max HP (min 20)[/color]")
		elif "stamina_potion_large" in item.id: new_lines.append("[color=#66d4ff]+60% Max Stamina (min 55)[/color]")
		elif "stamina_potion" in item.id: new_lines.append("[color=#66d4ff]+30% Max Stamina (min 25)[/color]")

	if is_comparing:
		_insp_new_header.text = "SELECTED (NEW)"
		_insp_new_header.visible = true

		for entry in STAT_ORDER:
			var k: String = str(entry["key"])
			var lbl_name: String = str(entry["label"])
			var is_pct: bool = bool(entry["is_pct"])
			var nv: float = get_item_stat_value(item, k)
			var ev: float = get_item_stat_value(cur_eq, k)
			if absf(nv) < 0.01 and absf(ev) < 0.01:
				continue
			var suffix: String = "%" if is_pct else ""
			var diff: float = nv - ev
			var n_int: int = int(round(nv))
			var delta_str: String = format_delta_bbcode(diff, is_pct)
			if n_int == 0 and ev > 0.01:
				# Stat is completely MISSING on the new item — highlight in red!
				new_lines.append("[color=#ff5c5c]%s: 0%s (-%d%s ▼)[/color]" % [lbl_name, suffix, int(round(ev)), suffix])
			else:
				new_lines.append("%s: +%d%s%s" % [lbl_name, n_int, suffix, delta_str])
		if new_lines.is_empty():
			new_lines.append("[color=#8c96ad]No combat stats[/color]")
		_insp_stats_rt.text = "\n".join(new_lines)

		# Right column: CURRENTLY EQUIPPED card
		_insp_eq_col.visible = true
		if cur_eq == null:
			_insp_eq_icon.texture = null
			_insp_eq_name.text = "(Empty Slot)"
			_insp_eq_name.add_theme_color_override("font_color", Color(0.45, 0.94, 0.56))
			_insp_eq_stats_rt.text = "[color=#4cff7a]Equipping grants all stats from the new item![/color]"
		else:
			_insp_eq_icon.texture = cur_eq.icon
			var eq_col: Color = ItemData.get_rarity_color(cur_eq.rarity)
			_insp_eq_name.text = cur_eq.name
			_insp_eq_name.add_theme_color_override("font_color", eq_col)
			var eq_lines: Array[String] = []
			for entry in STAT_ORDER:
				var k: String = str(entry["key"])
				var lbl_name: String = str(entry["label"])
				var is_pct: bool = bool(entry["is_pct"])
				var ev: float = get_item_stat_value(cur_eq, k)
				if absf(ev) < 0.01:
					continue
				var suffix: String = "%" if is_pct else ""
				eq_lines.append("%s: +%d%s" % [lbl_name, int(round(ev)), suffix])
			if eq_lines.is_empty():
				eq_lines.append("[color=#8c96ad]No combat stats[/color]")
			_insp_eq_stats_rt.text = "\n".join(eq_lines)
	else:
		_insp_new_header.text = "EQUIPPED STATS" if _selected_is_equip else "ITEM EFFECTS"
		_insp_new_header.visible = true
		_insp_eq_col.visible = false
		for entry in STAT_ORDER:
			var k: String = str(entry["key"])
			var lbl_name: String = str(entry["label"])
			var is_pct: bool = bool(entry["is_pct"])
			var nv: float = get_item_stat_value(item, k)
			if absf(nv) < 0.01:
				continue
			var suffix: String = "%" if is_pct else ""
			new_lines.append("[color=#8cf5a2]%s: +%d%s[/color]" % [lbl_name, int(round(nv)), suffix])
		_insp_stats_rt.text = "\n".join(new_lines)

	_btn_primary_action.disabled = false
	if _selected_is_equip:
		_btn_primary_action.text = "Unequip"
		_btn_sell_item.disabled = true
		_btn_sell_item.text = "Equipped"
	else:
		_btn_primary_action.text = "Use" if item.type == ItemData.ItemType.CONSUMABLE else "Equip"
		_btn_sell_item.disabled = item.type == ItemData.ItemType.CONSUMABLE
		_btn_sell_item.text = "Sell (+%dg)" % max(5, item.sell_value)
	_btn_drop_item.disabled = false

func _on_inspector_primary() -> void:
	if _selected_idx < 0: return
	_activate_slot(_selected_is_equip, _selected_idx)

func _on_inspector_sell() -> void:
	if _selected_is_equip or _selected_idx < 0 or not is_instance_valid(player_ref): return
	var gained = player_ref.inventory.sell_bag_slot(_selected_idx)
	if gained > 0:
		player_ref.collect_gold(gained)
	refresh_all()

func _on_inspector_drop() -> void:
	var item := _get_selected_item()
	if not item or not is_instance_valid(player_ref): return
	player_ref.drop_item_on_floor(item, _selected_is_equip, _selected_idx)
	refresh_all()

func _on_sell_junk_pressed() -> void:
	if not is_instance_valid(player_ref) or not player_ref.inventory: return
	var gained = player_ref.inventory.sell_junk_items(ItemData.Rarity.COMMON)
	if gained > 0:
		player_ref.collect_gold(gained)
		if StatBus:
			StatBus.spawn_text.emit(player_ref.global_position, "Sold Common Gear (+%dg)" % gained, Color.GOLD, false)
	refresh_all()
