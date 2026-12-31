extends PanelContainer
class_name TalentTreeModal
## SOUL-style 3-Tab Branching Talent Tree Window ([T])
## Tabs: Berserker (Arms) | Vanguard (Protection) | Warlord (Survival)
## Left: 4-tier branching node canvas with orthogonal gold/slate connector lines & rank badges
## Right: Selected Talent Inspector + Spend Point / Reset Talents buttons

signal closed

class TreeCanvas extends Control:
	var modal: TalentTreeModal = null
	func _draw() -> void:
		if modal:
			modal._draw_tree_connectors(self)

var player_ref: PlayerBase = null
var current_tab: int = 0
var selected_talent_id: String = "iron_might"

var _points_badge: Label
var _tab_buttons: Array[Button] = []
var _tree_canvas: TreeCanvas
var _node_widgets: Dictionary = {} # talent_id -> PanelContainer

# Inspector widgets
var _insp_icon: TextureRect
var _insp_name: Label
var _insp_rank: Label
var _insp_desc: Label
var _insp_req: Label
var _spend_btn: Button
var _reset_btn: Button

const NODE_SIZE := Vector2(64, 64)
const COL_X := [86.0, 238.0, 390.0]
const TIER_Y := [32.0, 128.0, 224.0, 320.0]

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(880, 530)
	add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_WINDOW, SoulTheme.GOLD_BORDER, 2, 6, 16))
	_build_layout()
	if StatBus:
		StatBus.talents_updated.connect(refresh_all)
		StatBus.talent_points_changed.connect(func(_u): refresh_all())

func bind_player(p: PlayerBase) -> void:
	player_ref = p
	refresh_all()

func _build_layout() -> void:
	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	add_child(root_vbox)

	# ── Header ───────────────────────────────────────────────────────────
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header)

	var title := Label.new()
	title.text = "Warrior Talents"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SoulTheme.style_label(title, 20, SoulTheme.GOLD_BRIGHT)
	header.add_child(title)

	_points_badge = Label.new()
	_points_badge.text = "1 Point Available"
	SoulTheme.style_label(_points_badge, 15, Color(0.45, 0.96, 0.58))
	header.add_child(_points_badge)

	_reset_btn = Button.new()
	_reset_btn.text = "Reset Talents"
	SoulTheme.style_button(_reset_btn, false, 13)
	_reset_btn.pressed.connect(_on_reset_pressed)
	header.add_child(_reset_btn)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(34, 30)
	SoulTheme.style_button(close_btn, true, 14)
	close_btn.pressed.connect(func(): closed.emit())
	header.add_child(close_btn)

	# ── 3 Specialization Tabs Row ────────────────────────────────────────
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root_vbox.add_child(tab_row)

	_tab_buttons.clear()
	for i in range(TalentComponent.TABS.size()):
		var t_info: Dictionary = TalentComponent.TABS[i]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 36)
		btn.text = "%s (0)" % str(t_info["name"])
		btn.pressed.connect(_on_tab_selected.bind(i))
		tab_row.add_child(btn)
		_tab_buttons.append(btn)

	# ── Body Split: Left Branching Canvas | Right Talent Inspector ───────
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(body)

	var canvas_frame := PanelContainer.new()
	canvas_frame.custom_minimum_size = Vector2(544, 412)
	canvas_frame.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(Color(0.04, 0.06, 0.12, 0.97), SoulTheme.SLATE_BORDER, 1, 5, 0))
	body.add_child(canvas_frame)

	_tree_canvas = TreeCanvas.new()
	_tree_canvas.modal = self
	_tree_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tree_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas_frame.add_child(_tree_canvas)

	# Right Inspector Panel
	var insp_frame := PanelContainer.new()
	insp_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_frame.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_INSET, SoulTheme.GOLD_DIM, 1, 5, 14))
	body.add_child(insp_frame)

	var insp_vbox := VBoxContainer.new()
	insp_vbox.add_theme_constant_override("separation", 10)
	insp_frame.add_child(insp_vbox)

	var top_card := HBoxContainer.new()
	top_card.add_theme_constant_override("separation", 12)
	insp_vbox.add_child(top_card)

	var ic_box := PanelContainer.new()
	ic_box.custom_minimum_size = Vector2(60, 60)
	ic_box.add_theme_stylebox_override("panel", SoulTheme.make_slot_style(SoulTheme.GOLD_BORDER))
	top_card.add_child(ic_box)

	_insp_icon = TextureRect.new()
	_insp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_insp_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic_box.add_child(_insp_icon)

	var title_col := VBoxContainer.new()
	title_col.alignment = BoxContainer.ALIGNMENT_CENTER
	top_card.add_child(title_col)

	_insp_name = Label.new()
	SoulTheme.style_label(_insp_name, 17, SoulTheme.GOLD_BRIGHT)
	title_col.add_child(_insp_name)

	_insp_rank = Label.new()
	SoulTheme.style_label(_insp_rank, 13, SoulTheme.TEXT_MUTED, 1)
	title_col.add_child(_insp_rank)

	_insp_desc = Label.new()
	_insp_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	SoulTheme.style_label(_insp_desc, 14, SoulTheme.TEXT_CREAM, 1)
	insp_vbox.add_child(_insp_desc)

	_insp_req = Label.new()
	_insp_req.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SoulTheme.style_label(_insp_req, 12, Color(1.0, 0.76, 0.32), 1)
	insp_vbox.add_child(_insp_req)

	_spend_btn = Button.new()
	_spend_btn.custom_minimum_size = Vector2(0, 40)
	_spend_btn.text = "Spend Talent Point"
	SoulTheme.style_button(_spend_btn, true, 14)
	_spend_btn.pressed.connect(_on_spend_pressed)
	insp_vbox.add_child(_spend_btn)

	_rebuild_tab_nodes()

func _on_tab_selected(idx: int) -> void:
	current_tab = idx
	# Default select root node of this tab
	for tid in TalentComponent.TALENT_DEFS.keys():
		var d: Dictionary = TalentComponent.TALENT_DEFS[tid]
		if int(d["tab"]) == current_tab and int(d["tier"]) == 0:
			selected_talent_id = tid
			break
	_rebuild_tab_nodes()
	refresh_all()

func _rebuild_tab_nodes() -> void:
	for c in _tree_canvas.get_children():
		c.queue_free()
	_node_widgets.clear()

	for tid in TalentComponent.TALENT_DEFS.keys():
		var def: Dictionary = TalentComponent.TALENT_DEFS[tid]
		if int(def["tab"]) != current_tab:
			continue
		var node_box := _create_talent_node(tid, def)
		var col_i = clampi(int(def["col"]), 0, 2)
		var tier_i = clampi(int(def["tier"]), 0, 3)
		node_box.position = Vector2(COL_X[col_i], TIER_Y[tier_i])
		node_box.size = NODE_SIZE
		_tree_canvas.add_child(node_box)
		_node_widgets[tid] = node_box

	_tree_canvas.queue_redraw()

func _create_talent_node(tid: String, def: Dictionary) -> PanelContainer:
	var box := PanelContainer.new()
	box.custom_minimum_size = NODE_SIZE
	box.mouse_filter = Control.MOUSE_FILTER_STOP

	var inner := Control.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(inner)

	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 6
	icon.offset_top = 6
	icon.offset_right = -6
	icon.offset_bottom = -6
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic_path = str(def["icon"])
	if ResourceLoader.exists(ic_path):
		icon.texture = load(ic_path)
	inner.add_child(icon)

	var badge := Label.new()
	badge.name = "RankBadge"
	badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	badge.offset_left = -36
	badge.offset_top = -18
	badge.offset_right = -3
	badge.offset_bottom = -1
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	SoulTheme.style_label(badge, 12, Color.WHITE, 2)
	inner.add_child(badge)

	box.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				var already_sel = (selected_talent_id == tid)
				selected_talent_id = tid
				if event.double_click or already_sel:
					_try_learn(tid)
				else:
					refresh_all()
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				selected_talent_id = tid
				_try_learn(tid)
	)
	return box

func _try_learn(tid: String) -> void:
	if not is_instance_valid(player_ref) or not player_ref.talents: return
	player_ref.talents.learn_talent(tid)
	refresh_all()

func _draw_tree_connectors(canvas: Control) -> void:
	if not is_instance_valid(player_ref) or not player_ref.talents:
		return
	var tal := player_ref.talents
	var tab_col: Color = TalentComponent.TABS[current_tab]["color"]
	# Subtle radial emblem glow behind the tree just like SOUL's talent window!
	canvas.draw_circle(Vector2(270, 196), 135.0, Color(tab_col.r, tab_col.g, tab_col.b, 0.10))
	canvas.draw_arc(Vector2(270, 196), 135.0, 0.0, TAU, 48, Color(tab_col.r, tab_col.g, tab_col.b, 0.20), 1.5)

	for tid in _node_widgets.keys():
		var def: Dictionary = TalentComponent.TALENT_DEFS[tid]
		var child_pos = Vector2(COL_X[int(def["col"])], TIER_Y[int(def["tier"])]) + NODE_SIZE * 0.5
		for req_id in def["prereqs"]:
			if not TalentComponent.TALENT_DEFS.has(req_id): continue
			var p_def: Dictionary = TalentComponent.TALENT_DEFS[req_id]
			var parent_pos = Vector2(COL_X[int(p_def["col"])], TIER_Y[int(p_def["tier"])]) + NODE_SIZE * 0.5
			var active = tal.get_rank(str(req_id)) > 0
			var line_col = SoulTheme.GOLD_BORDER if active else Color(0.24, 0.30, 0.44, 0.75)
			var w = 3.0 if active else 2.0
			var mid_y = (parent_pos.y + child_pos.y) * 0.5
			canvas.draw_line(Vector2(parent_pos.x, parent_pos.y), Vector2(parent_pos.x, mid_y), line_col, w)
			canvas.draw_line(Vector2(parent_pos.x, mid_y), Vector2(child_pos.x, mid_y), line_col, w)
			canvas.draw_line(Vector2(child_pos.x, mid_y), Vector2(child_pos.x, child_pos.y), line_col, w)

func refresh_all() -> void:
	if not is_inside_tree(): return
	if not is_instance_valid(player_ref):
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player_ref = players[0]
	if not is_instance_valid(player_ref) or not player_ref.talents:
		return

	var tal := player_ref.talents
	var unspent := tal.get_unspent_points()
	_points_badge.text = "%d Point%s Available" % [unspent, "" if unspent == 1 else "s"]
	_points_badge.add_theme_color_override("font_color", Color(0.42, 0.96, 0.56) if unspent > 0 else SoulTheme.TEXT_MUTED)
	_reset_btn.disabled = tal.get_total_spent() == 0

	# Style Tabs
	for i in range(_tab_buttons.size()):
		var t_info: Dictionary = TalentComponent.TABS[i]
		var btn := _tab_buttons[i]
		var spent_in_tab := tal.get_tab_spent(i)
		btn.text = "%s — %s (%d)" % [str(t_info["name"]), str(t_info["subtitle"]), spent_in_tab]
		var c: Color = t_info["color"]
		var active = (i == current_tab)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(c.r * 0.55, c.g * 0.55, c.b * 0.55, 0.95) if active else Color(0.08, 0.11, 0.20, 0.9)
		sb.set_border_width_all(2 if active else 1)
		sb.border_color = SoulTheme.GOLD_BRIGHT if active else Color(c.r, c.g, c.b, 0.55)
		sb.set_corner_radius_all(4)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("focus", sb)
		btn.add_theme_color_override("font_color", Color.WHITE if active else SoulTheme.TEXT_MUTED)
		btn.add_theme_font_size_override("font_size", 13)

	# Style Nodes
	for tid_var in _node_widgets.keys():
		var tid: String = str(tid_var)
		var box: PanelContainer = _node_widgets[tid]
		var def: Dictionary = TalentComponent.TALENT_DEFS[tid]
		var cur: int = tal.get_rank(tid)
		var mx: int = int(def["max_rank"])
		var learnable: bool = tal.can_learn(tid)
		var is_sel: bool = (tid == selected_talent_id)

		var icon: TextureRect = box.get_child(0).get_node("Icon")
		var badge: Label = box.get_child(0).get_node("RankBadge")
		badge.text = "%d/%d" % [cur, mx]

		var brd := SoulTheme.SLATE_BORDER
		var bg := SoulTheme.BG_SLOT
		if cur >= mx:
			brd = SoulTheme.GOLD_BRIGHT
			bg = Color(0.22, 0.18, 0.06, 0.96)
			badge.add_theme_color_override("font_color", SoulTheme.GOLD_BRIGHT)
			icon.self_modulate = Color.WHITE
		elif cur > 0:
			brd = Color(0.36, 0.88, 0.48)
			bg = Color(0.08, 0.18, 0.14, 0.96)
			badge.add_theme_color_override("font_color", Color(0.45, 0.98, 0.58))
			icon.self_modulate = Color.WHITE
		elif learnable:
			brd = Color(0.42, 0.84, 0.54)
			bg = Color(0.07, 0.14, 0.22, 0.96)
			badge.add_theme_color_override("font_color", Color.WHITE)
			icon.self_modulate = Color(0.92, 0.95, 1.0)
		else:
			brd = Color(0.18, 0.22, 0.34, 0.85)
			bg = Color(0.03, 0.04, 0.08, 0.92)
			badge.add_theme_color_override("font_color", Color(0.55, 0.58, 0.68))
			icon.self_modulate = Color(0.42, 0.45, 0.55, 0.72)

		if is_sel:
			brd = Color.WHITE if cur == 0 else SoulTheme.GOLD_BRIGHT
		box.add_theme_stylebox_override("panel", SoulTheme.make_slot_style(brd, bg, 3 if is_sel else 2))

	_tree_canvas.queue_redraw()
	_refresh_inspector(tal)

func _refresh_inspector(tal: TalentComponent) -> void:
	if not TalentComponent.TALENT_DEFS.has(selected_talent_id):
		return
	var def: Dictionary = TalentComponent.TALENT_DEFS[selected_talent_id]
	var cur := tal.get_rank(selected_talent_id)
	var mx := int(def["max_rank"])
	var ic_path = str(def["icon"])
	_insp_icon.texture = load(ic_path) if ResourceLoader.exists(ic_path) else null
	_insp_name.text = str(def["name"])
	var t_name = str(TalentComponent.TABS[int(def["tab"])]["name"])
	_insp_rank.text = "%s · Tier %d · Rank %d / %d" % [t_name, int(def["tier"]) + 1, cur, mx]
	_insp_desc.text = str(def["desc"])
	_insp_req.text = tal.get_lock_reason(selected_talent_id)
	var can = tal.can_learn(selected_talent_id)
	_spend_btn.disabled = not can
	_spend_btn.text = "Max Rank" if cur >= mx else ("Spend 1 Talent Point" if can else "Locked")

func _on_spend_pressed() -> void:
	_try_learn(selected_talent_id)

func _on_reset_pressed() -> void:
	if is_instance_valid(player_ref) and player_ref.talents:
		player_ref.talents.reset_talents()
		refresh_all()
