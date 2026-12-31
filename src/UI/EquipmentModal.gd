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

var _portrait_tex: TextureRect
var _portrait_caption: Label
var _bag_header_lbl: Label
var _gold_header_lbl: Label
var _stat_labels: Dictionary = {}

# Inspector widgets
var _insp_icon: TextureRect
var _insp_title: Label
var _insp_sub: Label
var _insp_stats: Label
var _insp_compare: Label
var _btn_primary_action: Button
var _btn_sell_item: Button
var _btn_drop_item: Button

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

	# Central Hero Portrait Card
	var portrait_card := PanelContainer.new()
	portrait_card.custom_minimum_size = Vector2(158, 252)
	portrait_card.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(Color(0.09, 0.08, 0.18, 0.98), SoulTheme.GOLD_DIM, 2, 5, 8))
	paperdoll_row.add_child(portrait_card)

	var p_vbox := VBoxContainer.new()
	p_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	p_vbox.add_theme_constant_override("separation", 6)
	portrait_card.add_child(p_vbox)

	_portrait_tex = TextureRect.new()
	_portrait_tex.custom_minimum_size = Vector2(132, 180)
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p_vbox.add_child(_portrait_tex)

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
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		SoulTheme.style_label(lbl, 13, SoulTheme.TEXT_CREAM, 1)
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
	bag_hint.text = "Click to Inspect · Right-Click / Double-Click to Equip or Use"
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
	SoulTheme.style_label(_insp_title, 16, SoulTheme.GOLD_BRIGHT)
	insp_mid.add_child(_insp_title)

	_insp_sub = Label.new()
	_insp_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SoulTheme.style_label(_insp_sub, 12, SoulTheme.TEXT_MUTED, 1)
	insp_mid.add_child(_insp_sub)

	var stat_cols := HBoxContainer.new()
	stat_cols.add_theme_constant_override("separation", 18)
	insp_mid.add_child(stat_cols)

	_insp_stats = Label.new()
	_insp_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SoulTheme.style_label(_insp_stats, 13, Color(0.55, 0.94, 0.62), 1)
	stat_cols.add_child(_insp_stats)

	_insp_compare = Label.new()
	_insp_compare.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SoulTheme.style_label(_insp_compare, 12, Color(0.75, 0.84, 1.0), 1)
	stat_cols.add_child(_insp_compare)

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
	var cell := PanelContainer.new()
	cell.custom_minimum_size = Vector2(56, 56) if not is_equip else Vector2(60, 58)
	cell.mouse_filter = Control.MOUSE_FILTER_STOP
	cell.add_theme_stylebox_override("panel", SoulTheme.make_slot_style())
	cell.set_meta("placeholder_path", placeholder_path)
	cell.set_meta("caption", caption)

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
	var char_cls = StatBus.selected_character if (StatBus and StatBus.selected_character != "") else "Warrior"
	_gold_header_lbl.text = "Gold: %d" % player_ref.gold
	_bag_header_lbl.text = "Bag (%d / %d)" % [inv.get_used_bag_count(), InventoryComponent.BAG_SIZE]
	_portrait_caption.text = "Lv.%d %s" % [player_ref.level, char_cls]

	var p_tex_path = "res://src/Assets/Characters/WARRIOR/IDLE 1.png" if char_cls == "Warrior" else "res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0087.png"
	if ResourceLoader.exists(p_tex_path):
		_portrait_tex.texture = load(p_tex_path)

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

	# Update Stats Grid
	_stat_labels["hp"].text = "Health: %d / %d" % [int(ceil(player_ref.hp)), int(player_ref.max_hp)]
	_stat_labels["mp"].text = "Stamina: %d / %d" % [int(player_ref.mp), int(player_ref.max_mp)]
	_stat_labels["melee"].text = "Attack Power: %d (ATT %d)" % [int(round(player_ref.base_melee_damage + player_ref.att * 0.65)), player_ref.att]
	_stat_labels["def"].text = "Armor (DEF): %d" % player_ref.def
	_stat_labels["crit"].text = "Crit Chance: %d%% (x%.2f)" % [int(round(player_ref.total_crit_chance * 100.0)), player_ref.total_crit_damage]
	_stat_labels["tempo"].text = "Atk Tempo: +%d%% (DEX %d)" % [int(round((player_ref.atk_speed_mult - 1.0) * 100.0)), player_ref.dex]
	_stat_labels["speed"].text = "Move Speed: %d (SPD %d)" % [int(55 + player_ref.spd * 5), player_ref.spd]
	_stat_labels["block"].text = "Shield Ward: %d%%" % int(round(player_ref.block_mitigation * 100.0))

	_refresh_inspector()

func _populate_cell(cell: PanelContainer, item: ItemData, count: int, is_selected: bool) -> void:
	var icon: TextureRect = cell.get_node("Control/Icon") if cell.has_node("Control/Icon") else cell.get_child(0).get_node("Icon")
	var cnt_lbl: Label = cell.get_child(0).get_node("CountLabel")
	var tag_lbl: Label = cell.get_child(0).get_node("SlotTag")

	if item:
		icon.texture = item.icon
		icon.self_modulate = Color.WHITE
		tag_lbl.visible = false
		cnt_lbl.visible = count > 1
		cnt_lbl.text = str(count)
		var r_col = ItemData.get_rarity_color(item.rarity)
		var brd = SoulTheme.GOLD_BRIGHT if is_selected else r_col
		var bg = SoulTheme.BG_SLOT_HOVER if is_selected else Color(r_col.r * 0.14, r_col.g * 0.14, r_col.b * 0.18, 0.95)
		cell.add_theme_stylebox_override("panel", SoulTheme.make_slot_style(brd, bg, 3 if is_selected else 2))
	else:
		var ph = str(cell.get_meta("placeholder_path", ""))
		icon.texture = load(ph) if (ph != "" and ResourceLoader.exists(ph)) else null
		icon.self_modulate = Color(0.65, 0.72, 0.88, 0.25)
		tag_lbl.visible = str(cell.get_meta("caption", "")) != ""
		cnt_lbl.visible = false
		var brd = SoulTheme.GOLD_BRIGHT if is_selected else SoulTheme.SLATE_BORDER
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
		_insp_stats.text = ""
		_insp_compare.text = ""
		_btn_primary_action.disabled = true
		_btn_sell_item.disabled = true
		_btn_drop_item.disabled = true
		return

	_insp_icon.texture = item.icon
	var r_col = ItemData.get_rarity_color(item.rarity)
	_insp_title.text = item.name
	_insp_title.add_theme_color_override("font_color", r_col)
	_insp_sub.text = "%s %s · %s" % [ItemData.get_rarity_name(item.rarity), ItemData.get_slot_type_name(item.type), item.description]

	var lines: Array[String] = []
	if item.type == ItemData.ItemType.CONSUMABLE:
		if "health_potion_large" in item.id: lines.append("+50% Max HP (min 45)")
		elif "health_potion" in item.id: lines.append("+25% Max HP (min 20)")
		elif "stamina_potion_large" in item.id: lines.append("+60% Max Stamina (min 55)")
		elif "stamina_potion" in item.id: lines.append("+30% Max Stamina (min 25)")
	if item.base_melee_damage > 0:
		lines.append("+%d Weapon Damage" % int(round(item.base_melee_damage)))
	if item.base_ranged_damage > 0:
		lines.append("+%d Ranged Damage" % int(round(item.base_ranged_damage)))
	for k in ["att", "def", "vit", "dex", "spd", "wis", "max_hp", "max_mp"]:
		var v = item.stats.get(k, 0)
		if v != 0:
			var label_map = {"att": "Attack", "def": "Armor", "vit": "Vitality", "dex": "Dexterity", "spd": "Speed", "wis": "Wisdom", "max_hp": "Max Health", "max_mp": "Max Stamina"}
			lines.append("+%d %s" % [int(round(float(v))), label_map.get(k, k.to_upper())])
	if item.crit_bonus > 0.001:
		lines.append("+%d%% Critical Chance" % int(round(item.crit_bonus * 100.0)))
	if item.block_bonus > 0.001:
		lines.append("+%d%% Block Mitigation" % int(round(item.block_bonus * 100.0)))
	_insp_stats.text = "\n".join(lines)

	# Comparison against equipped slot if inspecting a bag gear item
	var comp_lines: Array[String] = []
	var eq_slot = InventoryComponent.slot_index_for_type(item.type)
	if not _selected_is_equip and eq_slot != -1 and is_instance_valid(player_ref):
		var cur_eq: ItemData = player_ref.inventory.equipment[eq_slot]
		if cur_eq == null:
			comp_lines.append("vs Equipped: (Empty Slot)")
		else:
			comp_lines.append("vs %s:" % cur_eq.name)
			var d_melee = int(round(item.base_melee_damage - cur_eq.base_melee_damage))
			if d_melee != 0: comp_lines.append("%+d Weapon Dmg" % d_melee)
			for k in ["att", "def", "vit", "dex", "spd", "max_hp"]:
				var diff = int(round(float(item.stats.get(k, 0)) - float(cur_eq.stats.get(k, 0))))
				if diff != 0:
					comp_lines.append("%+d %s" % [diff, k.to_upper()])
	_insp_compare.text = "\n".join(comp_lines)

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
