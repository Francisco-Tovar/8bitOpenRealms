extends PanelContainer

@onready var name_label: Label = $VBox/NameLabel
@onready var desc_label: Label = $VBox/DescLabel
@onready var stats_label: Label = $VBox/StatsLabel
@onready var compare_label: Label = $VBox/CompareLabel
@onready var footer_label: Label = $VBox/FooterLabel

var current_item: ItemData = null
var is_ctrl_held: bool = false
var _compare_rt: RichTextLabel = null
var _power_label := Label.new() # What a talisman or trinket can do, apart from its numbers

func _ready():
	visible = false
	top_level = true # Draw completely on top of all UI controls inside the CanvasLayer!
	z_index = 100 # Keep on top of all UI elements
	custom_minimum_size = Vector2(280, 0)
	
	_power_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_power_label.custom_minimum_size.x = 260
	SoulTheme.style_label(_power_label, 13, Power.COLOR)
	$VBox.add_child(_power_label)
	$VBox.move_child(_power_label, desc_label.get_index() + 1)
	if compare_label:
		compare_label.visible = false
		_compare_rt = RichTextLabel.new()
		_compare_rt.name = "CompareRichText"
		_compare_rt.bbcode_enabled = true
		_compare_rt.fit_content = true
		_compare_rt.scroll_active = false
		_compare_rt.add_theme_font_size_override("normal_font_size", 12)
		_compare_rt.add_theme_color_override("default_color", Color(0.92, 0.94, 0.98))
		$VBox.add_child(_compare_rt)
		$VBox.move_child(_compare_rt, compare_label.get_index() + 1)
	
	StatBus.show_tooltip.connect(_on_show_tooltip)
	StatBus.hide_tooltip.connect(_on_hide_tooltip)
	
	add_theme_stylebox_override("panel", SoulTheme.make_panel_style(SoulTheme.BG_HUD_CARD))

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
	
	add_theme_stylebox_override("panel", SoulTheme.make_flat(SoulTheme.BG_INSET, rarity_color, 3, 10))
	
	desc_label.text = rarity_text + " | " + current_item.description
	if current_item.type == ItemData.ItemType.WEAPON:
		desc_label.text += "\n" + WeaponClass.describe(current_item)
	elif ArmorWeight.of(current_item) >= 0:
		desc_label.text += "\n" + ArmorWeight.describe(current_item)
	
	var owner_now := get_tree().get_first_node_in_group("player") as PlayerBase
	_power_label.text = Power.describe(current_item, owner_now != null and owner_now.powers.risen)
	_power_label.visible = _power_label.text != ""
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
			var label: String = Job.bar_name() if stat_name == "max_mp" else str(Attributes.LABELS.get(stat_name, stat_name.capitalize()))
			stats_text += "%s: +%d%s%s\n" % [label, val, range_str, " (does little for a %s)" % Job.now() if Attributes.is_weak(stat_name) else ""]

	if "crit_bonus" in current_item and current_item.crit_bonus > 0.001:
		stats_text += "CRIT CHANCE: +%d%%\n" % int(round(current_item.crit_bonus * 100.0))
	if "block_bonus" in current_item and current_item.block_bonus > 0.001:
		stats_text += "BLOCK / PARRY: +%d%%\n" % int(round(current_item.block_bonus * 100.0))
	if "sell_value" in current_item and current_item.type != ItemData.ItemType.CONSUMABLE:
		stats_text += "Value: %d Gold\n" % current_item.sell_value
			
	# Class restrictions
	if not current_item.allowed_classes.is_empty():
		stats_text += "Classes: " + ", ".join(current_item.allowed_classes) + "\n"
	elif InventoryComponent.slot_index_for_type(current_item.type) != -1:
		var can := Job.ALL.keys().filter(func(job: String) -> bool: return Job.can_use(job, current_item))
		stats_text += "Classes: %s\n" % ("All" if can.size() == Job.ALL.size() else ", ".join(can))
		
	stats_label.text = stats_text
	
	# Show comparison AUTOMATICALLY on hover for all equippable gear (no hidden CTRL gate!)
	var is_equippable = InventoryComponent.slot_index_for_type(current_item.type) != -1
	footer_label.visible = false
	compare_label.visible = false
	if is_equippable:
		_show_comparison()
	elif _compare_rt:
		_compare_rt.text = ""
		_compare_rt.visible = false
		
	# Force immediate size updates for VBox and this container
	$VBox.reset_size()
	reset_size()

func _show_comparison():
	if _compare_rt == null:
		return
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		_compare_rt.visible = false
		return
		
	var player = players[0]
	var inv = player.inventory
	if not inv:
		_compare_rt.visible = false
		return
		
	var slot_idx: int = InventoryComponent.slot_index_for_type(current_item.type)
	if slot_idx == -1:
		_compare_rt.visible = false
		return
		
	var worn: Array[ItemData] = inv.items_replaced_by(current_item)
	var verdict: Dictionary = EquipmentModal.get_compare_verdict(current_item, worn)
	var v_col: Color = verdict["color"]
	var v_hex: String = "#" + v_col.to_html(false)
	var lines: Array[String] = []
	lines.append("[color=%s][b]%s[/b][/color]" % [v_hex, str(verdict["text"])])

	if inv.equip_problem(current_item) != "":
		lines.append("[color=#ff5c5c]%s[/color]" % inv.equip_problem(current_item))
	if worn.is_empty():
		lines.append("[color=#7cf592]vs (Empty Slot) — upgrades everything![/color]")
	else:
		for eq_item in worn:
			var eq_hex: String = "#" + ItemData.get_rarity_color(eq_item.rarity).to_html(false)
			lines.append("vs [color=%s]%s[/color]" % [eq_hex, eq_item.name])
		for entry in EquipmentModal.STAT_ORDER:
			var k: String = str(entry["key"])
			var lbl_name: String = EquipmentModal.label_of(entry)
			var is_pct: bool = bool(entry["is_pct"])
			var nv: float = EquipmentModal.get_item_stat_value(current_item, k)
			var ev: float = EquipmentModal.sum_stat(worn, k)
			if absf(nv) < 0.01 and absf(ev) < 0.01:
				continue
			var suffix: String = "%" if is_pct else ""
			var diff: float = nv - ev
			var n_int: int = int(round(nv))
			if n_int == 0 and ev > 0.01:
				lines.append("[color=#ff5c5c]%s: 0%s (-%d%s ▼)[/color]" % [lbl_name, suffix, int(round(ev)), suffix])
			else:
				lines.append("%s: +%d%s%s" % [lbl_name, n_int, suffix, EquipmentModal.format_delta_bbcode(diff, is_pct)])
				
	_compare_rt.text = "\n".join(lines)
	_compare_rt.visible = true
