extends PanelContainer

@onready var name_label: Label = $VBox/NameLabel
@onready var desc_label: Label = $VBox/DescLabel
@onready var stats_label: Label = $VBox/StatsLabel
@onready var compare_label: Label = $VBox/CompareLabel
@onready var footer_label: Label = $VBox/FooterLabel

var current_item: ItemData = null
var is_ctrl_held: bool = false

func _ready():
	visible = false
	top_level = true # Draw completely on top of all UI controls inside the CanvasLayer!
	z_index = 100 # Keep on top of all UI elements
	custom_minimum_size = Vector2(280, 0)
	
	StatBus.show_tooltip.connect(_on_show_tooltip)
	StatBus.hide_tooltip.connect(_on_hide_tooltip)
	
	# Custom StyleBoxTexture using the premium slate-blue/grey metal tile (tile_0015)
	var sb = StyleBoxTexture.new()
	sb.texture = preload("res://src/Assets/uiPack/Tiles/Large tiles/Thick outline/tile_0015.png")
	sb.texture_margin_left = 8.0
	sb.texture_margin_top = 8.0
	sb.texture_margin_right = 8.0
	sb.texture_margin_bottom = 8.0
	sb.content_margin_left = 10
	sb.content_margin_top = 10
	sb.content_margin_right = 10
	sb.content_margin_bottom = 10
	add_theme_stylebox_override("panel", sb)

func _process(_delta):
	if visible:
		# Follow mouse
		var m_pos = get_global_mouse_position()
		var offset = Vector2(16, 16)
		
		# Force immediate size updates for VBox and this container
		$VBox.reset_size()
		reset_size()
		
		var size_rect = get_rect().size
		
		# Screen boundaries clamp
		var screen_rect = get_viewport().get_visible_rect()
		var target_pos = m_pos + offset
		
		if target_pos.x + size_rect.x > screen_rect.size.x:
			target_pos.x = m_pos.x - size_rect.x - 8
		if target_pos.y + size_rect.y > screen_rect.size.y:
			target_pos.y = m_pos.y - size_rect.y - 8
			
		# Clamp to screen viewport boundary so it never goes off-screen (e.g. left or top)
		var max_x = max(0.0, screen_rect.size.x - size_rect.x)
		var max_y = max(0.0, screen_rect.size.y - size_rect.y)
		target_pos.x = clamp(target_pos.x, 0.0, max_x)
		target_pos.y = clamp(target_pos.y, 0.0, max_y)
		
		global_position = target_pos
		
		# Detect CTRL key toggle dynamically
		var ctrl = Input.is_key_pressed(KEY_CTRL)
		if ctrl != is_ctrl_held:
			is_ctrl_held = ctrl
			_update_tooltip_content()

func _on_show_tooltip(item: ItemData, _global_pos: Vector2):
	current_item = item
	is_ctrl_held = Input.is_key_pressed(KEY_CTRL)
	_update_tooltip_content()
	visible = true

func _on_hide_tooltip():
	current_item = null
	visible = false

func _update_tooltip_content():
	if not current_item: return
	
	# Header & Rarity
	var rarity_color = Color.WHITE
	var rarity_text = "Common"
	
	match current_item.rarity:
		ItemData.Rarity.COMMON:
			rarity_color = Color.WHITE
			rarity_text = "Common"
		ItemData.Rarity.UNCOMMON:
			rarity_color = Color.LIGHT_GREEN
			rarity_text = "Uncommon"
		ItemData.Rarity.RARE:
			rarity_color = Color.DODGER_BLUE
			rarity_text = "Rare"
		ItemData.Rarity.EPIC:
			rarity_color = Color.MEDIUM_PURPLE
			rarity_text = "Epic"
		ItemData.Rarity.LEGENDARY:
			rarity_color = Color.GOLD
			rarity_text = "Legendary"
			
	name_label.text = current_item.name
	name_label.add_theme_color_override("font_color", rarity_color)
	
	var stylebox = StyleBoxFlat.new()
	stylebox.bg_color = Color(0.1, 0.1, 0.1, 0.95)
	stylebox.border_width_left = 2
	stylebox.border_width_top = 2
	stylebox.border_width_right = 2
	stylebox.border_width_bottom = 2
	stylebox.border_color = rarity_color
	stylebox.corner_radius_top_left = 4
	stylebox.corner_radius_top_right = 4
	stylebox.corner_radius_bottom_right = 4
	stylebox.corner_radius_bottom_left = 4
	stylebox.content_margin_left = 8
	stylebox.content_margin_top = 8
	stylebox.content_margin_right = 8
	stylebox.content_margin_bottom = 8
	add_theme_stylebox_override("panel", stylebox)
	
	desc_label.text = rarity_text + " | " + current_item.description
	
	# Base attributes display
	var stats_text = ""
	
	# Potion Heal / Stamina Restore
	if current_item.type == ItemData.ItemType.CONSUMABLE:
		if current_item.id == "health_potion_large":
			stats_text += "[Heal: 50% Max HP (min 45)]\n"
		elif current_item.id == "health_potion_small" or current_item.id == "health_potion":
			stats_text += "[Heal: 25% Max HP (min 20)]\n"
		elif current_item.id == "stamina_potion_large":
			stats_text += "[Restore: 60% Max Stamina (min 55)]\n"
		elif current_item.id == "stamina_potion_small":
			stats_text += "[Restore: 30% Max Stamina (min 25)]\n"
			
	# Weapon Damage
	if current_item.base_melee_damage > 0 or ("base_melee_damage_range" in current_item and current_item.base_melee_damage_range != Vector2.ZERO):
		var range_str = ""
		if "base_melee_damage_range" in current_item and current_item.base_melee_damage_range != Vector2.ZERO:
			range_str = " (%d-%d)" % [current_item.base_melee_damage_range.x, current_item.base_melee_damage_range.y]
		stats_text += "Base Melee Damage: +%d%s\n" % [current_item.base_melee_damage, range_str]
		
	if current_item.base_ranged_damage > 0 or ("base_ranged_damage_range" in current_item and current_item.base_ranged_damage_range != Vector2.ZERO):
		var range_str = ""
		if "base_ranged_damage_range" in current_item and current_item.base_ranged_damage_range != Vector2.ZERO:
			range_str = " (%d-%d)" % [current_item.base_ranged_damage_range.x, current_item.base_ranged_damage_range.y]
		stats_text += "Base Ranged Damage: +%d%s\n" % [current_item.base_ranged_damage, range_str]
		
	# Equipment Stats
	for stat_name in current_item.stats.keys():
		var val = current_item.stats[stat_name]
		var range_str = ""
		var has_range = "stat_ranges" in current_item and current_item.stat_ranges.has(stat_name)
		if has_range:
			var r_val = current_item.stat_ranges[stat_name]
			var min_r = 0
			var max_r = 0
			if r_val is Vector2 or r_val is Vector2i:
				min_r = int(r_val.x)
				max_r = int(r_val.y)
			elif r_val is Array and r_val.size() >= 2:
				min_r = int(r_val[0])
				max_r = int(r_val[1])
			range_str = " (%d-%d)" % [min_r, max_r]
			
		# Display stat if currently non-zero OR if it is a rolled stat that could be non-zero
		var has_potential = false
		if has_range:
			var r_val = current_item.stat_ranges[stat_name]
			if r_val is Vector2 or r_val is Vector2i:
				has_potential = int(r_val.y) > 0
			elif r_val is Array and r_val.size() >= 2:
				has_potential = int(r_val[1]) > 0
				
		if val != 0 or has_potential:
			stats_text += "%s: +%d%s\n" % [stat_name.to_upper(), val, range_str]

	if "crit_bonus" in current_item and current_item.crit_bonus > 0.001:
		stats_text += "CRIT CHANCE: +%d%%\n" % int(round(current_item.crit_bonus * 100.0))
	if "block_bonus" in current_item and current_item.block_bonus > 0.001:
		stats_text += "BLOCK / PARRY: +%d%%\n" % int(round(current_item.block_bonus * 100.0))
	if "sell_value" in current_item and current_item.type != ItemData.ItemType.CONSUMABLE:
		stats_text += "Value: %d Gold\n" % current_item.sell_value
			
	# Class restrictions
	if not current_item.allowed_classes.is_empty():
		stats_text += "Classes: " + ", ".join(current_item.allowed_classes) + "\n"
	else:
		stats_text += "Classes: All\n"
		
	stats_label.text = stats_text
	
	# Handle comparison if CTRL is held
	var is_equippable = InventoryComponent.slot_index_for_type(current_item.type) != -1
	
	if is_equippable:
		footer_label.visible = not is_ctrl_held
		if is_ctrl_held:
			_show_comparison()
		else:
			compare_label.text = ""
			compare_label.visible = false
	else:
		footer_label.visible = false
		compare_label.text = ""
		compare_label.visible = false
		
	# Force immediate size updates for VBox and this container
	$VBox.reset_size()
	reset_size()

func _show_comparison():
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		compare_label.text = "No player found to compare."
		compare_label.visible = true
		return
		
	var player = players[0]
	var inv = player.inventory
	if not inv:
		compare_label.text = "No inventory found."
		compare_label.visible = true
		return
		
	# Identify equipped slot
	var slot_idx = InventoryComponent.slot_index_for_type(current_item.type)
	
	if slot_idx == -1:
		compare_label.visible = false
		return
		
	var eq_item = inv.equipment[slot_idx]
	var comp_text = "== COMPARISON ==\n"
	
	if not eq_item:
		comp_text += "(Empty Slot: Upgrades Everything!)\n"
		if current_item.base_melee_damage > 0:
			comp_text += "Melee Damage: +%d (NEW)\n" % current_item.base_melee_damage
		if current_item.base_ranged_damage > 0:
			comp_text += "Ranged Damage: +%d (NEW)\n" % current_item.base_ranged_damage
		for stat_name in current_item.stats.keys():
			var val = current_item.stats[stat_name]
			if val != 0:
				comp_text += "%s: +%d (NEW)\n" % [stat_name.to_upper(), val]
	else:
		comp_text += "Compared with: %s\n" % eq_item.name
		
		# Damage compare
		if current_item.base_melee_damage > 0 or eq_item.base_melee_damage > 0:
			var diff = current_item.base_melee_damage - eq_item.base_melee_damage
			comp_text += "Melee Damage: %+d\n" % diff
			
		if current_item.base_ranged_damage > 0 or eq_item.base_ranged_damage > 0:
			var diff = current_item.base_ranged_damage - eq_item.base_ranged_damage
			comp_text += "Ranged Damage: %+d\n" % diff
			
		# Stats compare
		for stat_name in current_item.stats.keys():
			var val1 = current_item.stats.get(stat_name, 0.0)
			var val2 = eq_item.stats.get(stat_name, 0.0)
			if val1 != 0 or val2 != 0:
				var diff = val1 - val2
				comp_text += "%s: %+d\n" % [stat_name.to_upper(), diff]
				
	compare_label.text = comp_text
	compare_label.visible = true
