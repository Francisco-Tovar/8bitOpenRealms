extends PanelContainer
class_name VendorPanel
## The merchant's side of the inventory window while trading: his stock and a pile of bag items to sell.
## The stock itself belongs to the merchant (VendorNPC).
## Items in the pile stay in the bag until the sale is confirmed, so nothing can be lost.

const GEAR_COUNT := 6
const PRICE_MULT := 4 # Buying costs this many times what the item sells for
const PILE_COLUMNS := 8
const RESPEC_PRICE := 50 # Per talent point he makes you forget
const POTIONS := [
	preload("res://src/Items/consumables/HealthPotion_Small.tres"),
	preload("res://src/Items/consumables/StaminaPotion_Small.tres"),
]

class SellPile extends PanelContainer:
	var vendor: VendorPanel = null

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return data is Dictionary and not bool(data.get("is_equip", true))

	func _drop_data(_at: Vector2, data: Variant) -> void:
		vendor.add_to_pile(int(data["idx"]))

var modal: EquipmentModal = null
var stock: Array[Dictionary] = [] # {"item": ItemData, "price": int, "sold": bool, "endless": bool}; shared with the merchant
var pile: Array[Dictionary] = [] # The very dictionaries that sit in the bag

var _stock_cells: Array[PanelContainer] = []
var _price_labels: Array[Label] = []
var _pile_cells: Array[PanelContainer] = []
var _restock_btn: Button
var _total_lbl: Label
var _confirm_btn: Button
var _clear_btn: Button
var _respec_btn: Button
var _respec_armed := false # It takes a second click

func _init() -> void:
	custom_minimum_size = Vector2(360, 0)
	add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_INSET, SoulTheme.SLATE_BORDER, 1, 5, 12))

func _ready() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)

	var top := HBoxContainer.new()
	col.add_child(top)
	top.add_child(_label("For sale", 14, SoulTheme.GOLD_BRIGHT, true))
	_restock_btn = Button.new()
	SoulTheme.style_button(_restock_btn, false, 12)
	_restock_btn.tooltip_text = "Pay for a fresh set of items. The stock is also new on every run."
	_restock_btn.pressed.connect(_on_restock_pressed)
	top.add_child(_restock_btn)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	for i in GEAR_COUNT + POTIONS.size():
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		grid.add_child(box)
		var cell := _cell(Vector2(74, 62))
		cell.gui_input.connect(_on_stock_input.bind(i))
		box.add_child(cell)
		_stock_cells.append(cell)
		var price := _label("", 12, SoulTheme.TEXT_CREAM, false)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(price)
		_price_labels.append(price)

	col.add_child(HSeparator.new())
	col.add_child(_label("Your pile to sell", 14, SoulTheme.GOLD_BRIGHT, true))

	var drop := SellPile.new()
	drop.vendor = self
	drop.add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_INSET, SoulTheme.SLATE_BORDER, 1, 4, 6))
	col.add_child(drop)
	var pile_grid := GridContainer.new()
	pile_grid.columns = PILE_COLUMNS
	pile_grid.add_theme_constant_override("h_separation", 4)
	pile_grid.add_theme_constant_override("v_separation", 4)
	pile_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	drop.add_child(pile_grid)
	for i in InventoryComponent.BAG_SIZE:
		var cell := _cell(Vector2(36, 36))
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		cell.gui_input.connect(_on_pile_input.bind(i))
		pile_grid.add_child(cell)
		_pile_cells.append(cell)

	var hint := _label(TouchControls.say("Ctrl+Click or drag bag items here. Click one to take it back."), 11, SoulTheme.TEXT_MUTED, false)
	col.add_child(hint)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	var commons := Button.new()
	commons.text = "Add commons"
	SoulTheme.style_button(commons, false, 12)
	commons.pressed.connect(_on_add_commons)
	row.add_child(commons)
	_clear_btn = Button.new()
	_clear_btn.text = "Clear"
	SoulTheme.style_button(_clear_btn, false, 12)
	_clear_btn.pressed.connect(func():
		pile.clear()
		modal.refresh_all())
	row.add_child(_clear_btn)
	_total_lbl = _label("", 14, Color(1.0, 0.84, 0.28), true)
	_total_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_total_lbl)

	_confirm_btn = Button.new()
	SoulTheme.style_button(_confirm_btn, true, 14)
	_confirm_btn.pressed.connect(confirm_sale)
	col.add_child(_confirm_btn)

	col.add_child(HSeparator.new())
	_respec_btn = Button.new()
	SoulTheme.style_button(_respec_btn, false, 12)
	_respec_btn.tooltip_text = "One sip of something murky, and all your talent points are free to spend again."
	_respec_btn.pressed.connect(_on_respec_pressed)
	col.add_child(_respec_btn)

func _label(text: String, font_size: int, color: Color, expand: bool) -> Label:
	var lbl := Label.new()
	lbl.text = text
	SoulTheme.style_label(lbl, font_size, color, 1)
	if expand:
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return lbl

func _cell(cell_size: Vector2) -> PanelContainer:
	var cell := PanelContainer.new()
	cell.custom_minimum_size = cell_size
	cell.add_theme_stylebox_override("panel", SoulTheme.make_slot_style())
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(icon)
	return cell

func visit(npc: VendorNPC) -> void:
	pile.clear()
	_respec_armed = false
	if npc:
		stock = npc.stock

# --- Stock -------------------------------------------------------------------

static func roll_vendor_rarity() -> int:
	var r := randf()
	if r < 0.01: return ItemData.Rarity.LEGENDARY
	if r < 0.07: return ItemData.Rarity.EPIC
	if r < 0.30: return ItemData.Rarity.RARE
	if r < 0.75: return ItemData.Rarity.UNCOMMON
	return ItemData.Rarity.COMMON

func restock() -> void:
	var level: int = modal.player_ref.level
	stock.clear()
	var slots := [ItemData.ItemType.WEAPON, ItemData.ItemType.OFFHAND, ItemData.ItemType.HELMET, ItemData.ItemType.ARMOR,
		ItemData.ItemType.SHOES, ItemData.ItemType.RING, ItemData.ItemType.SCROLL, ItemData.ItemType.ARTIFACT]
	slots.shuffle()
	for i in GEAR_COUNT:
		var item := ItemGenerator.generate_item(maxi(1, level + randi_range(-1, 1)), 0, mini(roll_vendor_rarity() + (1 if randf() < 0.3 * Camp.rank("stall") else 0), ItemData.Rarity.LEGENDARY), slots[i])
		stock.append({"item": item, "price": roundi(item.sell_value * PRICE_MULT * (1.0 - Camp.dealer_discount())), "sold": false, "endless": false})
	for potion: ItemData in POTIONS:
		stock.append({"item": potion, "price": 25 + 5 * level, "sold": false, "endless": true})

func restock_price() -> int:
	return 40 + 20 * int(modal.player_ref.level)

func stock_item(idx: int) -> ItemData:
	if idx < 0 or idx >= stock.size() or stock[idx]["sold"]:
		return null
	return stock[idx]["item"]

func can_buy(idx: int) -> bool:
	return stock_item(idx) != null and modal.player_ref.gold >= int(stock[idx]["price"])

func buy(idx: int) -> void:
	if not can_buy(idx) or not modal.player_ref.inventory.add_to_bag(stock[idx]["item"], 1):
		AudioManager.play("denied")
		return
	stock[idx]["sold"] = not stock[idx]["endless"]
	AudioManager.play("buy")
	modal.player_ref.add_gold(-int(stock[idx]["price"]))
	modal.refresh_all()

func _on_restock_pressed() -> void:
	if modal.player_ref.gold < restock_price():
		return
	modal.player_ref.add_gold(-restock_price())
	restock()
	AudioManager.play("buy")
	modal.select_stock(-1)

func _on_stock_input(event: InputEvent, idx: int) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			modal.select_stock(idx)
			if event.double_click:
				buy(idx)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			modal.select_stock(idx)
			buy(idx)

# --- Sell pile -----------------------------------------------------------------

func is_in_pile(entry: Dictionary) -> bool:
	for p: Dictionary in pile:
		if is_same(p, entry):
			return true
	return false

func add_to_pile(bag_idx: int) -> void:
	var entry: Dictionary = modal.player_ref.inventory.bag[bag_idx]
	if entry["item"] and entry["item"].id == "life_gem":
		AudioManager.play("denied") # Even he will not touch it
	elif entry["item"] and not is_in_pile(entry):
		pile.append(entry)
		AudioManager.play("pickup")
	modal.refresh_all()

func toggle_pile(bag_idx: int) -> void:
	var entry: Dictionary = modal.player_ref.inventory.bag[bag_idx]
	if is_in_pile(entry):
		_take_back(entry)
	else:
		add_to_pile(bag_idx)

func _take_back(entry: Dictionary) -> void:
	for i in pile.size():
		if is_same(pile[i], entry):
			pile.remove_at(i)
			break
	AudioManager.play("ui_click")
	modal.refresh_all()

func _on_pile_input(event: InputEvent, idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if idx < pile.size():
			_take_back(pile[idx])

func _on_add_commons() -> void:
	for entry: Dictionary in modal.player_ref.inventory.bag:
		var item: ItemData = entry["item"]
		if item and item.type != ItemData.ItemType.CONSUMABLE and item.rarity == ItemData.Rarity.COMMON and not is_in_pile(entry):
			pile.append(entry)
	modal.refresh_all()

func pile_total() -> int:
	var total := 0
	for entry: Dictionary in pile:
		total += InventoryComponent.sell_price(entry["item"], int(entry["count"]))
	return total

func confirm_sale() -> void:
	var sold := pile.duplicate()
	pile.clear()
	var earned: int = modal.player_ref.inventory.sell_entries(sold)
	if earned > 0:
		AudioManager.play("sell")
		modal.player_ref.add_gold(earned)
	modal.refresh_all()

# --- Talents --------------------------------------------------------------------

func respec_price() -> int:
	return RESPEC_PRICE * modal.player_ref.talents.get_total_spent()

func _on_respec_pressed() -> void:
	var price := respec_price()
	if price == 0 or modal.player_ref.gold < price:
		return
	if not _respec_armed:
		_respec_armed = true
		get_tree().create_timer(3.0).timeout.connect(_disarm_respec)
		refresh()
		return
	_respec_armed = false
	modal.player_ref.add_gold(-price)
	modal.player_ref.talents.reset_talents()
	modal.refresh_all()

func _disarm_respec() -> void:
	_respec_armed = false
	refresh()

# --- Drawing -------------------------------------------------------------------

func refresh() -> void:
	var player := modal.player_ref
	if stock.is_empty():
		restock()
	# Forget entries that left the bag (equipped, drunk or dropped)
	pile = pile.filter(func(entry: Dictionary) -> bool:
		if entry["item"] == null:
			return false
		for slot: Dictionary in player.inventory.bag:
			if is_same(slot, entry):
				return true
		return false)

	_restock_btn.text = "Restock (%dg)" % restock_price()
	_restock_btn.disabled = player.gold < restock_price()
	var respec := respec_price()
	_respec_btn.disabled = respec == 0 or player.gold < respec
	_respec_btn.text = "No talents to forget" if respec == 0 else (("Sure? Click again to forget all (%dg)" if _respec_armed else "Forget all talents (%dg)") % respec)
	for i in _stock_cells.size():
		var item := stock_item(i)
		_paint(_stock_cells[i], item, modal.selected_stock == i)
		_price_labels[i].text = "Sold" if item == null else "%dg" % int(stock[i]["price"])
		_price_labels[i].add_theme_color_override("font_color", SoulTheme.TEXT_MUTED if item == null else (Color(1.0, 0.84, 0.28) if can_buy(i) else Color(1.0, 0.42, 0.42)))
	for i in _pile_cells.size():
		_paint(_pile_cells[i], pile[i]["item"] if i < pile.size() else null, false)
	_total_lbl.text = "%dg" % pile_total()
	_clear_btn.disabled = pile.is_empty()
	_confirm_btn.disabled = pile.is_empty()
	_confirm_btn.text = "Confirm sale" if pile.is_empty() else "Sell %d for %dg" % [pile.size(), pile_total()]

func _paint(cell: PanelContainer, item: ItemData, selected: bool) -> void:
	(cell.get_node("Icon") as TextureRect).texture = item.icon if item else null
	cell.add_theme_stylebox_override("panel", SoulTheme.make_item_slot(item, selected))
