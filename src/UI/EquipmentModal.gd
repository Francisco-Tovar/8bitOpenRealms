extends PanelContainer
class_name EquipmentModal
## SOUL-style Equipment & Bag Window ([I] / [C])
## Left: 8-slot Character Paperdoll flanking the portrait + stats table
## Right: 24-slot Bag Grid (8x3) + item inspector with a comparison table
## The merchant (set_merchant) and the coffer (open_coffer) take the place of the paperdoll.
## The window always has the size WINDOW: every text has a reserved place and is cut off, not wrapped.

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

const BAG_HINT := "Click to inspect · Double-Click to equip or use"
const COFFER_HINT := "Double-Click or Ctrl+Click to move, or drag"
const VENDOR_HINT := "Ctrl+Click: put on the sell pile"
const WINDOW := Vector2(1060, 660)
const COMPARE_ROWS := 10
const GOOD := Color(0.30, 1.0, 0.48)
const BAD := Color(1.0, 0.42, 0.42)

## Stats table: what the hero's numbers mean in play. Keys are those of PlayerBase.compute_stats().
const HERO_STATS := [
	{"key": "hit_damage", "label": "Damage per hit", "as": "int"},
	{"key": "melee_cooldown", "label": "Hits per second", "as": "rate"},
	{"key": "damage_per_second", "label": "Damage per second", "as": "int"},
	{"key": "total_crit_chance", "label": "Critical chance", "as": "pct"},
	{"key": "total_crit_damage", "label": "Critical damage", "as": "pct"},
	{"key": "max_hp", "label": "Health", "as": "int"},
	{"key": "max_mp", "label": "Stamina", "as": "int"},
	{"key": "def", "label": "Armor", "as": "int"},
	{"key": "block_mitigation", "label": "Damage blocked", "as": "pct"},
	{"key": "move_speed", "label": "Move speed", "as": "int"},
	{"key": "roll_wait", "label": "Wait after roll", "as": "sec"},
]

var player_ref: PlayerBase = null
var _equip_buttons: Dictionary = {} # eq_idx -> PanelContainer
var _bag_buttons: Array[PanelContainer] = []
var _selected_is_equip: bool = false
var _selected_idx: int = -1
var selected_stock: int = -1 # Vendor item being inspected, or -1
var vendor: VendorPanel
var coffer: CofferPanel
var _left_panel: PanelContainer
var _content: Control
var _title_lbl: Label
var _bag_hint: Label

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
		if data.has("coffer"):
			return not is_equip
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
			return item.can_be_equipped_by(char_cls) and inv.fits(item, slot_idx)
		if from_eq and not is_equip:
			var target_item: ItemData = inv.bag[slot_idx]["item"] if slot_idx >= 0 and slot_idx < inv.bag.size() else null
			if target_item == null:
				return true
			return target_item.can_be_equipped_by(char_cls) and inv.fits(target_item, from_idx)
		return false

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		if not (data is Dictionary) or modal == null or not is_instance_valid(modal.player_ref) or not modal.player_ref.inventory:
			return
		if data.has("coffer"):
			modal.coffer.take(int(data["coffer"]), slot_idx)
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
			modal.selected_stock = -1
			modal.refresh_all()
		else:
			AudioManager.play("denied")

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
var _stat_rows: Dictionary = {} # key -> [value Label, change Label]

# Stat comparison weights for quick upgrade pips & verdicts
const STAT_ORDER := [
	{"key": "melee", "label": "Weapon damage", "is_pct": false},
	{"key": "ranged", "label": "Ranged damage", "is_pct": false},
	{"key": "strength", "label": "Strength", "is_pct": false},
	{"key": "dexterity", "label": "Dexterity", "is_pct": false},
	{"key": "intellect", "label": "Intellect", "is_pct": false},
	{"key": "def", "label": "Armor", "is_pct": false},
	{"key": "max_hp", "label": "Health", "is_pct": false},
	{"key": "max_mp", "label": "Stamina", "is_pct": false},
	{"key": "vit", "label": "Vitality", "is_pct": false},
	{"key": "agility", "label": "Agility", "is_pct": false},
	{"key": "spd", "label": "Speed", "is_pct": false},
	{"key": "spirit", "label": "Spirit", "is_pct": false},
	{"key": "crit", "label": "Critical chance", "is_pct": true},
	{"key": "block", "label": "Block", "is_pct": true}
]

# Inspector widgets
var _insp_icon: TextureRect
var _insp_title: Label
var _insp_sub: Label
var _insp_desc: Label
var _insp_note: Label
var _compare_head: Array[Label] = []
var _compare_rows: Array = [] # COMPARE_ROWS arrays of 4 Labels: stat, this item, worn, change
var _btn_primary_action: Button
var _btn_sell_item: Button
var _btn_drop_item: Button

static func compute_item_power(item: ItemData) -> float:
	if item == null:
		return 0.0
	var p: float = 0.0
	p += float(item.base_melee_damage) * 2.2
	p += float(item.base_ranged_damage) * 1.4
	p += Attributes.attack(item.stats) * 2.5
	p += float(item.stats.get("def", 0.0)) * 2.4
	p += float(item.stats.get("max_hp", 0.0)) * 0.25
	p += float(item.stats.get("vit", 0.0)) * 2.0
	p += float(item.stats.get("agility", 0.0)) * 2.0
	p += float(item.stats.get("spd", 0.0)) * 1.6
	p += float(item.stats.get("spirit", 0.0)) * 1.4
	p += float(item.stats.get("max_mp", 0.0)) * 0.15 * (1.0 + 0.18 * (item.item_level - 1))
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

## Sum over several items, e.g. the sword and shield that a hammer replaces.
static func sum_stat(items: Array[ItemData], key: String) -> float:
	var total := 0.0
	for item in items:
		total += get_item_stat_value(item, key)
	return total

static func get_compare_verdict(new_item: ItemData, worn: Array[ItemData]) -> Dictionary:
	if worn.is_empty():
		return {"text": "★ EMPTY SLOT", "color": Color(0.27, 0.91, 0.44), "bg": Color(0.08, 0.24, 0.14, 0.96), "pip": "▲", "kind": "upgrade"}
	# A shield for more damage, or the other way round, is a choice and not an upgrade
	if new_item.type == ItemData.ItemType.WEAPON and WeaponClass.is_two_handed(new_item) != WeaponClass.is_two_handed(worn[0]):
		return {"text": "◆ TRADE-OFF", "color": Color(0.96, 0.72, 0.25), "bg": Color(0.24, 0.18, 0.06, 0.96), "pip": "◆", "kind": "sidegrade"}
	# So is one power for another, or for none
	if new_item.power != worn[0].power:
		return {"text": "◆ TRADE-OFF", "color": Color(0.96, 0.72, 0.25), "bg": Color(0.24, 0.18, 0.06, 0.96), "pip": "◆", "kind": "sidegrade"}
	# So is quick feet for thick skin
	if ArmorWeight.of(new_item) != ArmorWeight.of(worn[0]):
		return {"text": "◆ TRADE-OFF", "color": Color(0.96, 0.72, 0.25), "bg": Color(0.24, 0.18, 0.06, 0.96), "pip": "◆", "kind": "sidegrade"}
	var new_p: float = compute_item_power(new_item)
	var eq_p: float = 0.0
	for item in worn:
		eq_p += compute_item_power(item)
	var diff: float = new_p - eq_p
	if diff > 1.5:
		return {"text": "▲ UPGRADE", "color": Color(0.27, 0.91, 0.44), "bg": Color(0.08, 0.24, 0.14, 0.96), "pip": "▲", "kind": "upgrade"}
	elif diff < -1.5:
		return {"text": "▼ DOWNGRADE", "color": Color(1.0, 0.36, 0.36), "bg": Color(0.28, 0.08, 0.10, 0.96), "pip": "▼", "kind": "downgrade"}
	return {"text": "◆ SIDEGRADE", "color": Color(0.96, 0.72, 0.25), "bg": Color(0.24, 0.18, 0.06, 0.96), "pip": "◆", "kind": "sidegrade"}

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	# A plain Control does not grow with its children, so nothing inside can resize the window
	_content = Control.new()
	_content.custom_minimum_size = WINDOW
	_content.clip_contents = true
	add_child(_content)
	_content.add_child(root_vbox)
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# ── Header Row ───────────────────────────────────────────────────────
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header)

	_title_lbl = Label.new()
	SoulTheme.style_label(_title_lbl, 20, SoulTheme.GOLD_BRIGHT)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_lbl)

	_gold_header_lbl = Label.new()
	_gold_header_lbl.text = "Gold: 0"
	SoulTheme.style_label(_gold_header_lbl, 15, Color(1.0, 0.84, 0.28))
	header.add_child(_gold_header_lbl)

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
	_left_panel = left_panel
	vendor = VendorPanel.new()
	vendor.modal = self
	vendor.visible = false
	body.add_child(vendor)
	coffer = CofferPanel.new()
	coffer.modal = self
	coffer.visible = false
	body.add_child(coffer)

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
	portrait_card.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_INSET, SoulTheme.GOLD_DIM, 2, 5, 8))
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
	preview_avatar.scale = Vector2(4.0, 4.0)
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
	stats_box.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_INSET, SoulTheme.SLATE_BORDER, 1, 4, 10))
	left_vbox.add_child(stats_box)

	var stats_list := VBoxContainer.new()
	stats_list.add_theme_constant_override("separation", 5)
	stats_box.add_child(stats_list)
	for stat: Dictionary in HERO_STATS:
		var row := HBoxContainer.new()
		stats_list.add_child(row)
		var title := _cell_label(label_of(stat), 0, 14, SoulTheme.TEXT_MUTED)
		row.add_child(title)
		var value := _cell_label("", 64, 14, SoulTheme.TEXT_CREAM)
		var change := _cell_label("", 64, 14, GOOD)
		row.add_child(value)
		row.add_child(change)
		_stat_rows[stat["key"]] = [value, change, title]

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

	_bag_hint = Label.new()
	_bag_hint.text = TouchControls.say(BAG_HINT)
	SoulTheme.style_hint(_bag_hint, 12)
	bag_top.add_child(_bag_hint)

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
	insp_panel.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_INSET, SoulTheme.GOLD_DIM, 1, 5, 12))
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
	insp_mid.add_theme_constant_override("separation", 3)
	insp_hbox.add_child(insp_mid)

	_insp_title = _cell_label("", 0, 16, SoulTheme.GOLD_BRIGHT)
	_insp_title.mouse_filter = Control.MOUSE_FILTER_PASS # For the tooltip with the full name
	insp_mid.add_child(_insp_title)
	_insp_sub = _cell_label("", 0, 13, SoulTheme.TEXT_CREAM)
	insp_mid.add_child(_insp_sub)
	_insp_desc = _cell_label("", 0, 12, SoulTheme.TEXT_MUTED)
	_insp_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_desc.max_lines_visible = 3 # The last is for what the weight of armor does to him
	_insp_desc.custom_minimum_size.y = 66
	insp_mid.add_child(_insp_desc)
	_insp_note = _cell_label("", 0, 13, SoulTheme.GOLD_BRIGHT)
	insp_mid.add_child(_insp_note)

	var table := VBoxContainer.new()
	table.add_theme_constant_override("separation", 0)
	insp_mid.add_child(table)
	for i in COMPARE_ROWS + 1:
		var row := HBoxContainer.new()
		table.add_child(row)
		var size_px := 11 if i == 0 else 13
		var cells: Array[Label] = [_cell_label("", 0, size_px, SoulTheme.TEXT_MUTED), _cell_label("", 62, size_px, SoulTheme.TEXT_CREAM),
			_cell_label("", 62, size_px, SoulTheme.TEXT_MUTED), _cell_label("", 62, size_px, SoulTheme.TEXT_MUTED)]
		for cell in cells:
			row.add_child(cell)
		if i == 0:
			_compare_head = cells
		else:
			_compare_rows.append(cells)

	var act_col := VBoxContainer.new()
	act_col.custom_minimum_size = Vector2(132, 0)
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
	for btn: Button in [_btn_primary_action, _btn_sell_item, _btn_drop_item]:
		btn.clip_text = true

	set_merchant(null)

## Text with a fixed place: `width` px and right-aligned, or 0 for "whatever is left" and left-aligned.
func _cell_label(text: String, width: int, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	SoulTheme.style_label(lbl, font_size, color, 1)
	if width > 0:
		lbl.custom_minimum_size.x = width
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return lbl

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
	elif idx in InventoryComponent.HIDEABLE_SLOTS:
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
			if event.button_index == MOUSE_BUTTON_LEFT and (event.ctrl_pressed or TouchControls.on and event.double_click) and (vendor.visible or coffer.visible):
				if is_equip:
					pass
				elif coffer.visible:
					coffer.store(idx)
				else:
					vendor.toggle_pile(idx)
			elif event.button_index == MOUSE_BUTTON_LEFT:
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
	selected_stock = -1
	refresh_all()

func select_stock(idx: int) -> void:
	_selected_is_equip = false
	_selected_idx = -1
	selected_stock = idx
	refresh_all()

## The merchant he is trading with, or null to look at his own things.
func set_merchant(npc: VendorNPC) -> void:
	var trading := npc != null
	vendor.visit(npc)
	vendor.visible = trading
	coffer.visible = false
	_left_panel.visible = not trading
	_title_lbl.text = "Trading with the Shady Dealer" if trading else "Equipment & Inventory"
	_bag_hint.text = TouchControls.say(VENDOR_HINT if trading else BAG_HINT)
	_btn_sell_item.visible = trading
	select_stock(-1)

func open_coffer() -> void:
	set_merchant(null)
	coffer.visible = true
	_left_panel.visible = false
	_title_lbl.text = "Coffer"
	_bag_hint.text = TouchControls.say(COFFER_HINT)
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
		if coffer.visible:
			coffer.store(idx)
			return
		if item.type == ItemData.ItemType.CONSUMABLE:
			inv.use_item(idx, player_ref)
		else:
			AudioManager.play("equip" if inv.equip_item(idx, char_cls) else "denied")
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
	var char_cls: String = Job.now()
	_gold_header_lbl.text = "Gold: %d" % player_ref.gold
	_bag_header_lbl.text = "Bag (%d / %d)" % [inv.get_used_bag_count(), InventoryComponent.BAG_SIZE]
	_portrait_caption.text = "Lv.%d %s" % [player_ref.level, char_cls]

	if is_instance_valid(preview_avatar):
		preview_avatar.apply_equipment(inv)

	if vendor.visible:
		vendor.refresh()
	if coffer.visible:
		coffer.refresh()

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
		cell.modulate.a = 0.35 if vendor.visible and vendor.is_in_pile(entry) else 1.0

	# Stats, with what the selected bag or shop item would change
	var item := _get_selected_item()
	var now := player_ref.compute_stats(inv.equipment)
	var then := now
	if item and not _selected_is_equip and InventoryComponent.slot_index_for_type(item.type) != -1:
		then = player_ref.compute_stats(inv.equipment_with(item))
	for stat: Dictionary in HERO_STATS:
		var value := _shown(float(now[stat["key"]]), stat["as"])
		var row: Array = _stat_rows[stat["key"]]
		row[0].text = _format(value, stat["as"], false)
		row[2].text = label_of(stat) # He may have changed jobs since
		_paint_change(row[1], _shown(float(then[stat["key"]]), stat["as"]) - value, stat["as"])

	_refresh_inspector()

## "Stamina" is called rage or bloodlust in some jobs.
static func label_of(stat: Dictionary) -> String:
	match stat["key"]:
		"max_mp": return Job.bar_name()
		"roll_wait": return "Wait after " + str(Escape.of()["name"]).to_lower()
	return str(stat["label"]) + (" (weak)" if Attributes.is_weak(stat["key"]) else "") # Made for somebody else

## Rounded the way it is displayed, so that value + change always adds up.
static func _shown(raw: float, unit: String) -> float:
	match unit:
		"pct": return roundf(raw * 100.0)
		"rate": return snappedf(1.0 / maxf(raw, 0.01), 0.01)
		"sec": return snappedf(raw, 0.01)
	return roundf(raw)

static func _format(value: float, unit: String, signed: bool) -> String:
	var text := ("%.2f" % value) if unit in ["rate", "sec"] else str(int(value))
	return ("+" if signed and value > 0.0 else "") + text + ("%" if unit == "pct" else "")

static func _paint_change(lbl: Label, change: float, unit: String) -> void:
	lbl.text = "" if is_zero_approx(change) else _format(change, unit, true)
	lbl.add_theme_color_override("font_color", GOOD if (change > 0.0) != (unit == "sec") else BAD) # Waiting less is better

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
			var sb_hid := SoulTheme.make_flat(Color(0.28, 0.08, 0.08), Color(0.7, 0.25, 0.22), 1)
			vis_btn.add_theme_stylebox_override("normal", sb_hid)
			vis_btn.add_theme_stylebox_override("hover", sb_hid)
			vis_btn.add_theme_stylebox_override("pressed", sb_hid)
		else:
			vis_btn.text = "◉"
			vis_btn.add_theme_color_override("font_color", Color(0.91, 0.84, 0.60))
			var sb_vis := SoulTheme.make_flat(SoulTheme.BG_SLOT, SoulTheme.GOLD_BORDER, 1)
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
			if eq_slot != -1 and is_instance_valid(player_ref) and player_ref.inventory and player_ref.inventory.equip_problem(item) == "":
				var verdict: Dictionary = get_compare_verdict(item, player_ref.inventory.items_replaced_by(item))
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
	if selected_stock >= 0:
		return coffer.stock_item(selected_stock) if coffer.visible else vendor.stock_item(selected_stock)
	if not is_instance_valid(player_ref) or not player_ref.inventory or _selected_idx < 0:
		return null
	var inv := player_ref.inventory
	if _selected_is_equip:
		return inv.equipment[_selected_idx] if _selected_idx < inv.equipment.size() else null
	else:
		return inv.bag[_selected_idx]["item"] if _selected_idx < inv.bag.size() else null

func _refresh_inspector() -> void:
	var item := _get_selected_item()
	for row: Array in _compare_rows + [_compare_head]:
		for cell: Label in row:
			cell.text = ""
	_insp_note.text = ""
	_insp_note.add_theme_color_override("font_color", SoulTheme.GOLD_BRIGHT)
	_btn_primary_action.disabled = item == null
	_btn_sell_item.disabled = item == null or _selected_is_equip or selected_stock >= 0
	_btn_drop_item.disabled = item == null or selected_stock >= 0
	_btn_sell_item.text = "Sell"
	if item == null:
		_insp_icon.texture = null
		_insp_title.text = "Nothing selected"
		_insp_title.tooltip_text = ""
		_insp_title.add_theme_color_override("font_color", SoulTheme.TEXT_MUTED)
		_insp_sub.text = TouchControls.say("Click an item to see what it does.")
		_insp_desc.add_theme_color_override("font_color", SoulTheme.TEXT_MUTED)
		_insp_desc.text = "" if vendor.visible else "The shady dealer at the camp buys what you do not need."
		_btn_primary_action.text = "Equip"
		return

	var inv := player_ref.inventory
	_insp_icon.texture = item.icon
	_insp_title.text = item.name
	_insp_title.tooltip_text = item.name
	_insp_title.add_theme_color_override("font_color", ItemData.get_rarity_color(item.rarity))
	_insp_sub.text = "%s %s" % [ItemData.get_rarity_name(item.rarity),
		WeaponClass.describe(item).to_lower() if item.type == ItemData.ItemType.WEAPON else ArmorWeight.label(item)]
	_insp_desc.add_theme_color_override("font_color", Power.COLOR if item.power != "" else SoulTheme.TEXT_MUTED)
	_insp_desc.text = Power.describe(item, player_ref.powers.risen) if item.power != "" else item.description + ("\n" + ArmorWeight.describe(item) if ArmorWeight.of(item) >= 0 else "")

	var wearable := InventoryComponent.slot_index_for_type(item.type) != -1
	var problem := "" if _selected_is_equip or not wearable else inv.equip_problem(item)
	var worn: Array[ItemData] = []
	var comparing := wearable and not _selected_is_equip
	if comparing:
		worn = inv.items_replaced_by(item)
		if problem != "":
			_insp_note.text = problem
			_insp_note.add_theme_color_override("font_color", BAD)
		elif worn.is_empty():
			_insp_note.text = "This slot is empty"
			_insp_note.add_theme_color_override("font_color", GOOD)
		else:
			_insp_note.text = "Replaces " + " and ".join(worn.map(func(w: ItemData) -> String: return w.name))
	elif item.type == ItemData.ItemType.CONSUMABLE:
		_insp_note.text = _potion_text(item)

	var heads := ["STAT", "THIS ITEM", "WORN", "CHANGE"] if comparing else ["STAT", "THIS ITEM", "", ""]
	var row_idx := 0
	for stat: Dictionary in STAT_ORDER:
		var unit := "pct" if stat["is_pct"] else "int"
		var here := roundf(get_item_stat_value(item, stat["key"]))
		var there := roundf(sum_stat(worn, stat["key"]))
		if (here == 0.0 and there == 0.0) or row_idx >= COMPARE_ROWS:
			continue
		var cells: Array = _compare_rows[row_idx]
		row_idx += 1
		cells[0].text = label_of(stat)
		cells[0].modulate.a = 0.5 if Attributes.is_weak(stat["key"]) else 1.0
		cells[1].text = _format(here, unit, false) if here != 0.0 else "-"
		if comparing:
			cells[2].text = _format(there, unit, false) if there != 0.0 else "-"
			_paint_change(cells[3], here - there, unit)
	if row_idx > 0:
		for i in 4:
			_compare_head[i].text = heads[i]

	if coffer.visible:
		_btn_primary_action.text = "Take out" if selected_stock >= 0 else "Put away"
	elif selected_stock >= 0:
		_btn_primary_action.text = "Buy (%dg)" % int(vendor.stock[selected_stock]["price"])
		_btn_primary_action.disabled = not vendor.can_buy(selected_stock)
	elif _selected_is_equip:
		_btn_primary_action.text = "Unequip"
	else:
		_btn_primary_action.text = "Equip" if wearable else "Use"
		_btn_primary_action.disabled = problem != ""
		var entry: Dictionary = inv.bag[_selected_idx]
		_btn_sell_item.text = "Take back" if vendor.is_in_pile(entry) else "Sell (+%dg)" % InventoryComponent.sell_price(item, int(entry["count"]))

static func _potion_text(item: ItemData) -> String:
	var large := "large" in item.id
	if "health" in item.id:
		return "Restores 50% of your health, at least 45" if large else "Restores 25% of your health, at least 20"
	return "Restores 60% of your stamina, at least 55" if large else "Restores 30% of your stamina, at least 25"

func _on_inspector_primary() -> void:
	if selected_stock >= 0:
		if coffer.visible:
			coffer.take(selected_stock)
		else:
			vendor.buy(selected_stock)
		return
	if _selected_idx < 0: return
	_activate_slot(_selected_is_equip, _selected_idx)

func _on_inspector_sell() -> void:
	if _selected_is_equip or _selected_idx < 0 or not is_instance_valid(player_ref): return
	# Everything is sold through the merchant's pile, so there is always a confirm step
	vendor.toggle_pile(_selected_idx)

func _on_inspector_drop() -> void:
	var item := _get_selected_item()
	if not item or not is_instance_valid(player_ref): return
	player_ref.drop_item_on_floor(item, _selected_is_equip, _selected_idx)
	refresh_all()
