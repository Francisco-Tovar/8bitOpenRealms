extends ColorRect
class_name SlotUI

var is_equip: bool = false
var idx: int = -1
var parent_ui: Control = null

var tooltip_timer: Timer = null

func _ready():
	init_slot()

func init_slot():
	if not tooltip_timer:
		tooltip_timer = Timer.new()
		tooltip_timer.one_shot = true
		tooltip_timer.wait_time = 1.0
		tooltip_timer.timeout.connect(_on_tooltip_timer_timeout)
		add_child(tooltip_timer)
		
	if not mouse_entered.is_connected(_on_mouse_entered):
		mouse_entered.connect(_on_mouse_entered)
	if not mouse_exited.is_connected(_on_mouse_exited):
		mouse_exited.connect(_on_mouse_exited)

func _on_mouse_entered():
	if not parent_ui: return
	if not parent_ui.player_ref:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			parent_ui.player_ref = players[0]
	if not parent_ui.player_ref: return
	
	var inv = parent_ui.player_ref.inventory
	if not inv: return
	
	var item = inv.equipment[idx] if is_equip else inv.bag[idx]["item"]
	if not item: return
	tooltip_timer.start()

func _on_mouse_exited():
	tooltip_timer.stop()
	StatBus.hide_tooltip.emit()

func _on_tooltip_timer_timeout():
	if not parent_ui: return
	if not parent_ui.player_ref:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			parent_ui.player_ref = players[0]
	if not parent_ui.player_ref: return
	
	var inv = parent_ui.player_ref.inventory
	if not inv: return
	
	var item = inv.equipment[idx] if is_equip else inv.bag[idx]["item"]
	if not item: return
	StatBus.show_tooltip.emit(item, global_position)

func _get_drag_data(_at_position: Vector2):
	if tooltip_timer:
		tooltip_timer.stop()
	StatBus.hide_tooltip.emit()
	if not parent_ui: return null
	if not parent_ui.player_ref:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			parent_ui.player_ref = players[0]
	if not parent_ui.player_ref: return null
	var inv = parent_ui.player_ref.inventory
	var item = inv.equipment[idx] if is_equip else inv.bag[idx]["item"]
	if not item: return null
	
	# Create drag preview
	var preview = TextureRect.new()
	preview.texture = item.icon
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.size = size
	preview.self_modulate = Color(1, 1, 1, 0.75)
	
	# Center preview under mouse
	var c = Control.new()
	c.add_child(preview)
	preview.position = -size / 2
	set_drag_preview(c)
	
	return {
		"source_slot": self,
		"is_equip": is_equip,
		"idx": idx,
		"item": item
	}

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary) or not data.has("item"): return false
	
	# If this is an equipment slot, check type and class restrictions
	if is_equip:
		var item = data["item"]
		if idx == 0 and item.type != ItemData.ItemType.WEAPON: return false
		if idx == 1 and item.type != ItemData.ItemType.ARMOR: return false
		if idx == 2 and item.type != ItemData.ItemType.SHOES: return false
		if idx == 3 and item.type != ItemData.ItemType.SCROLL: return false
		if idx == 4 and item.type != ItemData.ItemType.ARTIFACT: return false
		
		var char_class = StatBus.selected_character if StatBus else "Knight"
		if not item.can_be_equipped_by(char_class): return false
		
	return true

func _drop_data(_at_position: Vector2, data: Variant):
	if not parent_ui or not parent_ui.player_ref: return
	var inv = parent_ui.player_ref.inventory
	var src_slot = data["source_slot"]
	
	# Execute swap/move
	if src_slot.is_equip and is_equip:
		# Swapping equipment slots (they are of different types, so they cannot be swapped!)
		pass
	elif src_slot.is_equip and not is_equip:
		# Unequip to bag slot
		inv.unequip_item_to_slot(src_slot.idx, idx)
	elif not src_slot.is_equip and is_equip:
		# Equip from bag slot
		var char_class = StatBus.selected_character if StatBus else "Knight"
		inv.equip_item_to_slot(src_slot.idx, idx, char_class)
	elif not src_slot.is_equip and not is_equip:
		# Swap bag slots!
		inv.swap_bag_slots(src_slot.idx, idx)
		
	parent_ui.update_ui()
