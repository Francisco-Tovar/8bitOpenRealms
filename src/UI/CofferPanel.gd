extends PanelContainer
class_name CofferPanel
## The coffer's side of the inventory window: the tabs of the Stash, 30 slots each.

const COLUMNS := 6
const CELL := Vector2(51, 51)
const TAB_NAMES := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"]

class CofferCell extends PanelContainer:
	var panel: CofferPanel = null
	var idx := -1

	func _get_drag_data(_at: Vector2) -> Variant:
		var item := panel.stock_item(idx)
		if item == null:
			return null
		var preview := Control.new()
		var icon := TextureRect.new()
		icon.texture = item.icon
		icon.size = Vector2(48, 48)
		icon.position = Vector2(-24, -24)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		preview.add_child(icon)
		set_drag_preview(preview)
		return {"coffer": idx, "item": item}

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return data is Dictionary and (data.has("coffer") or not bool(data.get("is_equip", true)))

	func _drop_data(_at: Vector2, data: Variant) -> void:
		if data.has("coffer"):
			Stash.swap(panel.tab, int(data["coffer"]), idx)
			panel.modal.refresh_all()
		else:
			panel.store(int(data["idx"]), idx)

var modal: EquipmentModal = null
var tab := 0
var _tab_row: HBoxContainer
var _cells: Array[CofferCell] = []
var _used_lbl: Label

func _init() -> void:
	custom_minimum_size = Vector2(360, 0)
	add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_INSET, SoulTheme.SLATE_BORDER, 1, 5, 12))

func _ready() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", 4)
	col.add_child(_tab_row)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	for i in Stash.TAB_SIZE:
		var cell := CofferCell.new()
		cell.panel = self
		cell.idx = i
		cell.custom_minimum_size = CELL
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		var count := Label.new()
		count.name = "Count"
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.size_flags_vertical = Control.SIZE_SHRINK_END
		SoulTheme.style_label(count, 12, Color.WHITE, 2)
		cell.add_child(count)
		cell.gui_input.connect(_on_cell_input.bind(i))
		grid.add_child(cell)
		_cells.append(cell)
	_used_lbl = Label.new()
	SoulTheme.style_label(_used_lbl, 13, SoulTheme.TEXT_MUTED, 1)
	col.add_child(_used_lbl)
	var note := Label.new()
	note.text = "Shared by all your jobs. What lies here survives your death."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SoulTheme.style_label(note, 13, SoulTheme.TEXT_MUTED, 1)
	col.add_child(note)

func stock_item(idx: int) -> ItemData:
	return Stash.tabs()[tab][idx]["item"] if idx >= 0 and idx < Stash.TAB_SIZE else null

func store(bag_idx: int, at: int = -1) -> void:
	AudioManager.play("equip" if Stash.put(tab, bag_idx, modal.player_ref, at) else "denied")
	modal.refresh_all()

func take(idx: int, at: int = -1) -> void:
	AudioManager.play("pickup" if Stash.take(tab, idx, modal.player_ref, at) else "denied")
	modal.select_stock(-1)

func _on_cell_input(event: InputEvent, idx: int) -> void:
	if event is InputEventMouseButton and event.pressed:
		var left: bool = event.button_index == MOUSE_BUTTON_LEFT
		if event.button_index == MOUSE_BUTTON_RIGHT or (left and (event.ctrl_pressed or event.double_click)):
			take(idx)
		elif left:
			modal.select_stock(idx)

func _show_tab(idx: int) -> void:
	tab = idx
	modal.select_stock(-1)

func _buy_tab() -> void:
	if Stash.buy_tab(modal.player_ref):
		AudioManager.play("buy")
		_show_tab(Stash.tabs().size() - 1)
	else:
		AudioManager.play("denied")

func refresh() -> void:
	var tabs := Stash.tabs()
	tab = mini(tab, tabs.size() - 1)
	for child in _tab_row.get_children():
		_tab_row.remove_child(child)
		child.queue_free()
	for i in tabs.size():
		var btn := Button.new()
		btn.text = TAB_NAMES[i]
		btn.custom_minimum_size = Vector2(30, 30)
		SoulTheme.style_button(btn, i == tab, 13, 6)
		btn.pressed.connect(_show_tab.bind(i))
		_tab_row.add_child(btn)
	var price := Stash.tab_price()
	if price > 0:
		var more := Button.new()
		more.text = "+ %dg" % price
		more.tooltip_text = "Buy another tab with %d slots" % Stash.TAB_SIZE
		more.disabled = modal.player_ref.gold < price
		SoulTheme.style_button(more, false, 13, 6)
		more.pressed.connect(_buy_tab)
		_tab_row.add_child(more)
	var used := 0
	for i in _cells.size():
		var entry: Dictionary = tabs[tab][i]
		var item: ItemData = entry["item"]
		used += 1 if item else 0
		(_cells[i].get_node("Icon") as TextureRect).texture = item.icon if item else null
		(_cells[i].get_node("Count") as Label).text = str(entry["count"]) if int(entry["count"]) > 1 else ""
		_cells[i].add_theme_stylebox_override("panel", SoulTheme.make_item_slot(item, modal.selected_stock == i))
	_used_lbl.text = "Tab %s: %d of %d slots used" % [TAB_NAMES[tab], used, Stash.TAB_SIZE]
