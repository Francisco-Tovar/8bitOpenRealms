extends Control

@onready var equipment_container = $Equipment
@onready var bag_container = $Bag

var player_ref = null

var placeholders = {
	0: preload("res://src/Assets/GreyIcons/dagger.png"), # Weapon (Dagger)
	1: preload("res://src/Assets/GreyIcons/armor.png"),  # Armor
	2: preload("res://src/Assets/GreyIcons/boots.png"),  # Shoes (Boots)
	3: preload("res://src/Assets/GreyIcons/scroll.png"), # Scroll (Scroll/Ability)
	4: preload("res://src/Assets/GreyIcons/ring.png")    # Artifact (Ring)
}

func _ready():
	_connect_slots()
	
	# Hook to StatBus to find the player dynamically when stats broadcast
	if StatBus and StatBus.has_signal("stats_updated"):
		StatBus.stats_updated.connect(_on_stats_updated)

func _connect_slots():
	# Equip slots
	for i in range(equipment_container.get_child_count()):
		var slot = equipment_container.get_child(i)
		_setup_slot(slot, true, i)

	# Bag slots
	for i in range(bag_container.get_child_count()):
		var slot = bag_container.get_child(i)
		_setup_slot(slot, false, i)

func _setup_slot(slot: ColorRect, is_equip: bool, idx: int):
	slot.set_script(preload("res://src/UI/SlotUI.gd"))
	slot.is_equip = is_equip
	slot.idx = idx
	slot.parent_ui = self
	slot.init_slot() # Initialize signals and tooltip timer on dynamically attached script!
	
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	slot.color = Color(0, 0, 0, 0) # Make background transparent in-game so only item icons show
	
	# Create TextureRect for the item icon
	var icon = TextureRect.new()
	icon.name = "Icon"
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE # IMPORTANT: Avoid blocking double click on slot!
	slot.add_child(icon)
	
	# Create a label for stack count (useful for potions)
	var count_label = Label.new()
	count_label.name = "CountLabel"
	count_label.add_theme_font_size_override("font_size", 12)
	count_label.add_theme_color_override("font_color", Color.WHITE)
	count_label.add_theme_color_override("font_outline_color", Color.BLACK)
	count_label.add_theme_constant_override("outline_size", 4)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	count_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	count_label.position = Vector2(-2, -2) # slight padding
	count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE # IMPORTANT: Avoid blocking double click!
	slot.add_child(count_label)
	count_label.visible = false
	
	# Create a label for hotkey tip (Q for bag slot 0, E for bag slot 4)
	if not is_equip and (idx == 0 or idx == 4):
		var key_label = Label.new()
		key_label.name = "KeybindTip"
		key_label.text = "[Q]" if idx == 0 else "[E]"
		key_label.add_theme_font_size_override("font_size", 14)
		key_label.add_theme_color_override("font_color", Color.ORANGE)
		key_label.add_theme_color_override("font_outline_color", Color.BLACK)
		key_label.add_theme_constant_override("outline_size", 3)
		key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		key_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		
		# Position "justo fuera y abajo del slot":
		key_label.position = Vector2(1, 40)
		key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(key_label)
	
	slot.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
			_handle_double_click(is_equip, idx)
	)

func _handle_double_click(is_equip: bool, idx: int):
	if not player_ref or not player_ref.inventory: return
	
	var inv = player_ref.inventory
	if is_equip:
		inv.unequip_item(idx)
	else:
		var slot_data = inv.bag[idx]
		var item = slot_data["item"]
		if item and item.type == ItemData.ItemType.CONSUMABLE:
			inv.use_item(idx, player_ref)
		else:
			var char_class = StatBus.selected_character if StatBus else "Knight"
			inv.equip_item(idx, char_class)
		
	update_ui()

func _on_stats_updated(_att=0, _def=0, _spd=0, _dex=0, _vit=0, _wis=0):
	# Finds the player when stats are updated
	if not is_inside_tree(): return
	var tree = get_tree()
	if not tree: return
	
	var players = tree.get_nodes_in_group("player")
	if players.size() > 0:
		if player_ref != players[0]:
			player_ref = players[0]
			if not player_ref.inventory.inventory_changed.is_connected(update_ui):
				player_ref.inventory.inventory_changed.connect(update_ui)
			update_ui()

func update_ui():
	if not player_ref or not player_ref.inventory: return
	var inv = player_ref.inventory
	
	# Update Equipment UI with Placeholder Silhouettes
	for i in range(5):
		if i < equipment_container.get_child_count():
			var slot = equipment_container.get_child(i)
			var icon = slot.get_node("Icon")
			var item = inv.equipment[i]
			if item:
				icon.texture = item.icon
				icon.self_modulate = Color(1, 1, 1, 1.0) # Full opacity
			else:
				icon.texture = placeholders.get(i)
				icon.self_modulate = Color(1, 1, 1, 0.40) # Faint silhouette opacity!
			slot.get_node("CountLabel").visible = false # Equipment doesn't stack
				
	# Update Bag UI
	for i in range(8):
		if i < bag_container.get_child_count():
			var slot = bag_container.get_child(i)
			var icon = slot.get_node("Icon")
			var bag_data = inv.bag[i]
			var item = bag_data["item"]
			var count = bag_data["count"]
			
			icon.self_modulate = Color(1, 1, 1, 1.0) # Full opacity
			if item:
				icon.texture = item.icon
				var lbl = slot.get_node("CountLabel")
				if count > 1:
					lbl.text = str(count)
					lbl.visible = true
				else:
					lbl.visible = false
			else:
				icon.texture = null
				slot.get_node("CountLabel").visible = false
