extends Node
## Checks the combat, loot and vendor rules in a running scene:
##   godot --headless --path . res://tools/test_gameplay.tscn
## Set PART to a number from 1 to 6 to run only that part, e.g. all six side by side (each with its own APPDATA).

var _failed := 0
var hero: PlayerBase

func _check(ok: bool, what: String) -> void:
	print("PASS: " if ok else "FAIL: ", what)
	if not ok:
		_failed += 1

func _damage_from(dir: Vector2) -> float:
	hero.hp = hero.max_hp
	hero.iframe_timer = 0.0
	hero.take_damage(50.0, hero.global_position + dir * 30.0, false)
	return hero.max_hp - hero.hp

func _ready() -> void:
	WorldManager.enabled = false
	hero = load("res://src/Player/Warrior.tscn").instantiate()
	add_child(hero)
	for i in 4: await get_tree().physics_frame

	var part := OS.get_environment("PART") # Empty: all of them, one after the other
	if part in ["", "1"]:
		_test_guard()
		await _test_roll()
		_test_avatar()
		await _test_pickup()
		_test_vendor()
		await _test_window_size()
		await _test_weapons()
		await _test_two_hand_parry()
		await _test_everything_can_be_hit()
	if part in ["", "2"]:
		await _test_action_bar()
		await _test_hud()
		_test_talents()
		_test_balance()
		_test_item_stats()
		_test_sounds()
	hero.free()
	if part in ["", "3"]:
		await _test_death_blow()
		_test_power_items()
		await _test_powers()
		await _test_camp()
		await _test_loop()
		await _test_run()
	if part in ["", "4"]:
		await _test_jobs()
		await _test_coffer()
		await _test_menus()
		await _test_touch()
	if part in ["", "5"]:
		_test_talent_book()
		await _test_bars()
		await _test_top_talents(["Barbarian", "Assassin"])
		await _test_dual_wield()
		await _test_test_heroes()
		await _test_crate_drops()
		await _test_small_foes()
		await _test_telegraphs()
	if part in ["", "6"]:
		await _test_top_talents(["Warrior", "Druid", "Necromancer", "Sorceress"])
		await _test_small_effects()
		await _test_touch_charge()
		await _test_leap()
		await _test_escapes()
		await _test_who_guards()
		await _test_backstab()
		await _test_armor_weight()
		await _test_attributes()
		await _test_specializations()
	print("RESULT: ", "all passed" if _failed == 0 else "%d failed" % _failed)
	get_tree().quit(_failed)

func _test_guard() -> void:
	hero.set_physics_process(false)
	hero.is_blocking = true
	hero.look_dir = Vector2.RIGHT
	hero.parry_window_timer = 0.0
	var front := _damage_from(Vector2.RIGHT)
	var back := _damage_from(Vector2.LEFT)
	_check(front < back * 0.6, "guard cuts damage from the front (%.0f) but not from behind (%.0f)" % [front, back])
	_check(is_equal_approx(_damage_from(Vector2.from_angle(deg_to_rad(75))), back), "75 degrees off is outside the base arc")
	hero.parry_window_timer = 0.3
	_check(_damage_from(Vector2.LEFT) > 0.0, "no parry from behind")
	hero.parry_window_timer = 0.3
	_check(_damage_from(Vector2.RIGHT) == 0.0, "parry works from the front")
	hero.talents.ranks["stalwart_guard"] = 2
	hero.recalculate_stats()
	hero.parry_window_timer = 0.0
	_check(_damage_from(Vector2.from_angle(deg_to_rad(75))) < back * 0.6, "Stalwart Guard widens the arc to %d degrees" % hero.block_arc)
	hero.talents.ranks["aegis_of_kings"] = 1
	hero.recalculate_stats()
	_check(_damage_from(Vector2.LEFT) < back * 0.6, "Aegis guards every direction")
	hero.talents.ranks.clear()
	hero.recalculate_stats()
	hero._stop_blocking()
	hero.iframe_timer = 0.0
	hero.set_physics_process(true)

func _test_roll() -> void:
	hero.mp = hero.max_mp
	var from := hero.global_position
	hero._perform_dodge(Vector2.RIGHT)
	_check(is_equal_approx(hero.mp, hero.max_mp - 30.0), "a roll costs 30 stamina")
	_check(hero.collision_mask & PlayerBase.ENEMY_LAYER == 0, "rolls pass through enemies")
	hero.hp = hero.max_hp
	await get_tree().create_timer(0.9).timeout
	hero.take_damage(50.0, hero.global_position + Vector2.RIGHT, false)
	_check(hero.hp >= hero.max_hp and not hero.is_dodging, "still invincible 0.9s after the roll began")
	await get_tree().create_timer(0.25).timeout
	hero.mp = hero.max_mp
	_check(not hero.can_roll(), "1.15s after a roll began he cannot roll again yet")
	hero.take_damage(50.0, hero.global_position + Vector2.RIGHT, false)
	_check(hero.hp < hero.max_hp, "vulnerable again after 1.15s")
	_check(hero.collision_mask & PlayerBase.ENEMY_LAYER != 0, "enemies are solid again")
	await get_tree().create_timer(0.9).timeout
	_check(hero.can_roll(), "but 2s after it he can")
	print("  roll distance: %d px" % hero.global_position.distance_to(from))

func _test_avatar() -> void:
	var a := hero.avatar
	var inv := hero.inventory
	for t in [ItemData.ItemType.ARMOR, ItemData.ItemType.SHOES, ItemData.ItemType.HELMET, ItemData.ItemType.ARTIFACT, ItemData.ItemType.RING, ItemData.ItemType.SCROLL]:
		inv.equipment[InventoryComponent.slot_index_for_type(t)] = ItemGenerator.generate_item(3, 0, ItemData.Rarity.EPIC, t)
	inv.hidden_slots = [true, false, false, true, true, false, true, true] # As an old save could have it
	inv.inventory_changed.emit()
	_check(a.weapon_pivot.visible and a.shield_pivot.visible, "weapon and shield cannot be hidden")
	_check(not a.trinket_orb.visible, "the gem hides, even with a rare ring on")
	inv.toggle_slot_visibility(4)
	_check(a.trinket_orb.visible, "the gem shows again")
	inv.toggle_slot_visibility(0)
	_check(a.weapon_pivot.visible, "the weapon toggle does nothing")
	for d: Array in [[Vector2.UP, "_up"], [Vector2.DOWN, "_down"], [Vector2.RIGHT, ""], [Vector2(1, 1), ""]]:
		a.face(d[0])
		_check(a._view == d[1] and a.body_sprite.texture != null and a.head_sprite.texture != null and a.armor_sprite.texture != null and a.boots_sprite.texture != null, "facing %s uses the '%s' art" % d)

func _test_pickup() -> void:
	hero.iframe_timer = 0.0
	hero.inventory.clear_bag()
	var drop: DroppedItem = load("res://src/Items/DroppedItem.tscn").instantiate()
	drop.item_resource = ItemGenerator.generate_item(1)
	drop.position = hero.global_position
	add_child(drop)
	for i in 5: await get_tree().physics_frame
	_check(hero.inventory.get_used_bag_count() == 0, "walking over an item leaves it there")
	_check(drop.is_clickable_at(drop.global_position + Vector2(8, 0)) and drop.is_in_reach_of(hero), "a click next to the hero reaches it")
	drop.pick_up(hero)
	_check(hero.inventory.get_used_bag_count() == 1, "picking it up puts it in the bag")
	drop = load("res://src/Items/DroppedItem.tscn").instantiate()
	drop.item_resource = ItemGenerator.generate_item(1)
	drop.position = hero.global_position + Vector2(200, 0)
	add_child(drop)
	_check(not drop.is_in_reach_of(hero), "far items are out of reach")
	drop.queue_free()
	var gold := hero.gold
	var coin: Node2D = load("res://src/Items/GoldCoin.tscn").instantiate()
	coin.position = hero.global_position
	add_child(coin)
	for i in 5: await get_tree().physics_frame
	_check(hero.gold == gold + 1, "gold is still picked up by walking")

func _test_vendor() -> void:
	var window := EquipmentModal.new()
	add_child(window)
	hero.inventory.clear_bag()
	hero.level = 6
	hero.apply_level_growth()
	hero.gold = 100000
	window.bind_player(hero)
	_check(not window.vendor.visible and not window._btn_sell_item.visible, "the bag alone offers no trading")
	var npc := VendorNPC.new()
	add_child(npc)
	window.set_merchant(npc)
	var v := window.vendor
	var wares := VendorPanel.GEAR_COUNT + VendorPanel.POTIONS.size()
	_check(v.stock.size() == wares, "the vendor stocks %d things" % wares)
	var in_level := true
	for i in VendorPanel.GEAR_COUNT:
		in_level = in_level and absi(v.stock[i]["item"].item_level - 6) <= 1
	_check(in_level, "gear is within one level of the hero")
	var price: int = v.stock[0]["price"]
	var item: ItemData = v.stock[0]["item"]
	v.buy(0)
	_check(hero.gold == 100000 - price and hero.inventory.bag[0]["item"] == item and v.stock_item(0) == null, "buying takes %dg, hands over the item and empties the slot" % price)
	v.buy(0)
	_check(hero.gold == 100000 - price, "a sold item cannot be bought twice")
	_check(v.stock.all(func(ware: Dictionary) -> bool: return ware["item"].id != "life_gem"), "he sells no LifeGems")
	hero.gold = 0
	v.buy(1)
	_check(v.stock_item(1) != null and hero.gold == 0, "no gold, no sale")

	hero.inventory.add_to_bag(ItemGenerator.generate_item(3))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.ctrl_pressed = true
	window._bag_buttons[0].gui_input.emit(click)
	_check(v.pile.size() == 1 and hero.inventory.get_used_bag_count() == 2, "Ctrl+Click puts an item on the pile")
	window._bag_buttons[1].gui_input.emit(click)
	window._bag_buttons[1].gui_input.emit(click)
	_check(v.pile.size() == 1, "Ctrl+Click again takes it back")
	hero.inventory.swap_bag_slots(0, 5)
	var worth := v.pile_total()
	_check(worth > 0 and worth < price, "it sells for less than it cost (%dg)" % worth)
	v.confirm_sale()
	_check(hero.gold == worth and hero.inventory.get_used_bag_count() == 1 and hero.inventory.bag[5]["item"] == null and v.pile.is_empty(), "confirming pays the total shown and sells only the pile")
	hero.inventory.bag[1] = {"item": ItemGenerator.generate_item(3, 0, 0, ItemData.ItemType.RING), "count": 1} # Something anyone can wear
	v.add_to_pile(1)
	window._activate_slot(false, 1)
	_check(v.pile.is_empty(), "equipping an item takes it off the pile")
	window.set_merchant(null)
	window.set_merchant(npc)
	_check(v.stock_item(0) == null and v.stock_item(1) != null, "the merchant remembers what he sold")
	npc.free()
	var rares := 0
	var great := 0
	for i in 20000:
		var r := VendorPanel.roll_vendor_rarity()
		rares += int(r == ItemData.Rarity.RARE)
		great += int(r > ItemData.Rarity.RARE)
	print("  vendor odds: rare %.0f%%, epic or better %.1f%% per item" % [rares / 200.0, great / 200.0])
	window.queue_free()

## The window must keep its size, and its contents must fit, whatever is selected.
func _test_window_size() -> void:
	var window := EquipmentModal.new()
	add_child(window)
	window.bind_player(hero)
	hero.gold = 1234567
	var npc := VendorNPC.new()
	add_child(npc)
	var sizes := {}
	var content: Control = window._content.get_child(0)
	var biggest := Vector2.ZERO
	var rows := 0
	for run in 60:
		hero.level = 1 + run
		hero.apply_level_growth()
		hero.inventory.clear_bag()
		for slot in 8:
			var type: int = [ItemData.ItemType.WEAPON, ItemData.ItemType.ARMOR, ItemData.ItemType.SHOES, ItemData.ItemType.SCROLL, ItemData.ItemType.ARTIFACT, ItemData.ItemType.HELMET, ItemData.ItemType.OFFHAND, ItemData.ItemType.RING][slot]
			hero.inventory.equipment[slot] = ItemGenerator.generate_item(1 + run, 0, run % 5, type) if run % 7 else null
			hero.inventory.bag[slot]["item"] = ItemGenerator.generate_item(1 + run, 0, (run + slot) % 5, type)
		hero.inventory.bag[8] = {"item": VendorPanel.POTIONS[run % 2], "count": 99}
		hero.inventory.inventory_changed.emit()
		for trading in [false, true]:
			window.set_merchant(npc if trading else null)
			for pick in 10:
				window._select_slot(false, pick) if pick < 9 else window._select_slot(true, run % 8)
				if trading and pick < 4:
					window.vendor.add_to_pile(pick)
				if run % 6 == 0:
					await get_tree().process_frame
				sizes[window.get_combined_minimum_size()] = true
				biggest = biggest.max(content.get_combined_minimum_size())
				rows = maxi(rows, window._compare_rows.filter(func(r: Array) -> bool: return r[0].text != "").size())
	_check(sizes.size() == 1, "the inventory window keeps one size through 1200 selections %s" % [sizes.keys()])
	_check(biggest.x <= EquipmentModal.WINDOW.x and biggest.y <= EquipmentModal.WINDOW.y, "its contents fit inside (need %s of %s, %d comparison rows)" % [biggest, EquipmentModal.WINDOW, rows])
	window.queue_free()
	npc.queue_free()
	hero.inventory.clear_bag()

func _weapon(base: String, level: int = 5) -> ItemData:
	return ItemGenerator.generate_item(level, 0, ItemData.Rarity.COMMON, ItemData.ItemType.WEAPON, base)

func _test_weapons() -> void:
	hero.level = 5
	hero.apply_level_growth()
	hero.set_physics_process(false)
	hero.talents.ranks.clear()
	var inv := hero.inventory
	inv.clear_bag()
	for i in 8: inv.equipment[i] = null
	var shield := ItemGenerator.generate_item(5, 0, ItemData.Rarity.COMMON, ItemData.ItemType.OFFHAND)

	hero.global_position = Vector2(300, 300) # Away from the mouse, so that he has something to aim at
	# Rhythm: how long until the blow lands, how hard it is
	var foe: EnemyBase = load("res://src/Enemies/Crab.tscn").instantiate()
	add_child(foe)
	foe.set_physics_process(false)
	var lands := {}
	# The first swing is a warm-up: loading on first use makes one long frame
	for base: String in ["Steel Dirk", "Steel Dirk", "Iron Broadsword", "Siege Warhammer"]:
		inv.equipment[0] = _weapon(base)
		inv.inventory_changed.emit()
		foe.hp = 100000.0
		foe.global_position = hero.global_position + (hero.get_global_mouse_position() - hero.global_position).normalized() * 20.0
		for i in 3: await get_tree().physics_frame
		hero._combo_step = 0
		var time := 0.0
		var hit_at := 0.0
		hero._swing_sword()
		while hero.is_swinging and time < 2.0:
			await get_tree().process_frame
			time += get_process_delta_time()
			if hit_at == 0.0 and foe.hp < 100000.0:
				hit_at = time
		lands[base] = [hit_at, time, 100000.0 - foe.hp]
		print("  %s: lands after %.2fs, swing %.2fs, damage %.0f, cooldown %.2fs" % [base, hit_at, time, 100000.0 - foe.hp, hero.melee_cooldown])
	var d: Array = lands["Steel Dirk"]
	var s: Array = lands["Iron Broadsword"]
	var m: Array = lands["Siege Warhammer"]
	_check(d[0] > 0.0 and d[0] < s[0] and s[0] < m[0] and d[1] < s[1] and s[1] < m[1], "dagger is quicker than sword, sword is quicker than hammer")
	_check(m[2] > d[2] * 1.7, "a hammer blow is far heavier than a stab")
	_check(Engine.time_scale > 0.0 and foe._stagger_timer > 0.2, "a hammer staggers its target")
	foe.free()

	# Two hands
	inv.equipment[0] = _weapon("Iron Broadsword")
	inv.equipment[6] = shield
	inv.bag[0]["item"] = _weapon("Siege Warhammer")
	_check(inv.equip_item(0, "Warrior") and inv.equipment[6] == null and WeaponClass.kind_of(inv.equipment[0]) == "hammer", "taking up a hammer puts the shield away")
	_check(inv.get_used_bag_count() == 2, "sword and shield are both in the bag")
	var at: int = inv.bag.map(func(e: Dictionary) -> ItemData: return e["item"]).find(shield)
	_check(not inv.equip_item(at, "Warrior") and inv.equipment[6] == null and inv.bag[at]["item"] == shield, "no shield while holding a hammer")
	_check(hero.block_mitigation == 0.0, "a hammer cannot block")
	inv.unequip_item(0)
	_check(inv.equip_item(at, "Warrior") and inv.equipment[6] == shield, "with the hammer gone the shield goes on")
	inv.clear_bag()
	inv.equipment[0] = _weapon("Iron Broadsword")
	for i in inv.bag.size(): inv.bag[i] = {"item": _weapon("Siege Warhammer"), "count": 1}
	_check(not inv.equip_item(0, "Warrior") and inv.equipment[6] == shield, "with a full bag the swap is refused and nothing is lost")
	inv.clear_bag()
	inv.equipment[0] = _weapon("Iron Maul")
	var old_save := inv.serialize_inventory()
	inv.deserialize_inventory(old_save)
	_check(inv.equipment[6] == null and inv.get_used_bag_count() == 1, "an old save with hammer and shield is put right")
	var colossal := _weapon("Iron Broadsword")
	colossal.name = "Colossal Iron Broadsword"
	_check(not WeaponClass.is_two_handed(colossal), "a Colossal sword is still a sword")
	inv.clear_bag()
	hero.set_physics_process(true)

func _hurt() -> float:
	hero.hp = hero.max_hp
	hero.iframe_timer = 0.0
	hero.take_damage(20.0, hero.global_position + hero.look_dir * 30.0, false)
	return hero.max_hp - hero.hp

## Both hands on the weapon: half a second of parry per press, then open.
func _test_two_hand_parry() -> void:
	hero.inventory.equipment[6] = null
	hero.inventory.equipment[0] = _weapon("Siege Warhammer")
	hero.inventory.inventory_changed.emit()
	hero.mp = hero.max_mp
	hero.is_dodging = false
	Input.action_press("shoot_secondary") # And keeps holding it
	for i in 2: await get_tree().physics_frame
	Input.action_press("shoot")
	await get_tree().create_timer(0.3).timeout
	_check(hero.is_blocking and not hero.is_swinging, "0.3s in he still parries, and cannot attack meanwhile")
	Input.action_release("shoot")
	await get_tree().create_timer(0.3).timeout
	_check(not hero.is_blocking and _hurt() > 0.0, "after half a second the parry drops, even with the button held")
	Input.action_release("shoot_secondary")
	await get_tree().physics_frame
	Input.action_press("shoot_secondary")
	for i in 2: await get_tree().physics_frame
	Input.action_release("shoot_secondary")
	_check(not hero.is_blocking, "a missed parry cannot be repeated at once")
	await get_tree().create_timer(0.4).timeout
	Input.action_press("shoot_secondary")
	for i in 2: await get_tree().physics_frame
	Input.action_release("shoot_secondary")
	await get_tree().create_timer(0.2).timeout
	_check(hero.is_blocking and _hurt() == 0.0, "a tap is enough, and the next parry throws the hit back")
	_check(not hero.is_blocking and hero._parry_recovery == 0.0, "after a good parry he can strike or parry again at once")
	# Raising the guard breaks off a swing
	hero.melee_cooldown_timer = 0.0
	Input.action_press("shoot")
	for i in 3: await get_tree().physics_frame
	Input.action_release("shoot")
	var was_swinging := hero.is_swinging
	Input.action_press("shoot_secondary")
	for i in 3: await get_tree().physics_frame
	for i in 2: await get_tree().process_frame
	Input.action_release("shoot_secondary")
	_check(was_swinging and hero.is_blocking and not hero.is_swinging, "a parry breaks off his own swing")
	hero._stop_blocking()
	hero.iframe_timer = 0.0

## Every kind of thing a weapon can hit takes a real swing from every kind of weapon.
func _test_everything_can_be_hit() -> void:
	hero.set_physics_process(false)
	var missed: Array[String] = []
	var targets: Array = []
	for kind in 5:
		targets.append(["res://src/World/BreakableObject.tscn", kind])
	for path in ["res://src/Enemies/Crab.tscn", "res://src/Enemies/RollyPolly.tscn", "res://src/Enemies/Bat.tscn", "res://src/Enemies/EliteCrab.tscn", "res://src/Enemies/EliteScorpion.tscn", "res://src/Bosses/Minotaur.tscn"]:
		targets.append([path, -1])
	for base: String in ["Steel Dirk", "Iron Broadsword", "Siege Warhammer"]:
		hero.inventory.equipment[0] = _weapon(base)
		hero.inventory.inventory_changed.emit()
		for target: Array in targets:
			var body: Node2D = load(target[0]).instantiate()
			if target[1] >= 0:
				body.kind = target[1]
			add_child(body)
			body.set_physics_process(false)
			body.hp = 1e6
			body.global_position = hero.global_position + (hero.get_global_mouse_position() - hero.global_position).normalized() * 24.0
			for i in 3: await get_tree().physics_frame
			await hero._swing_sword()
			if body.hp >= 1e6:
				missed.append("%s on %s %d" % [base, target[0].get_file(), target[1]])
			body.free()
	_check(missed.is_empty(), "all weapons hit crates, barrels, urns, enemies and the boss %s" % [missed])
	hero.set_physics_process(true)

func _test_action_bar() -> void:
	var bar := hero.action_bar
	var before := bar.slots.duplicate()
	hero.inventory.equipment[0] = _weapon("Iron Broadsword")
	hero.is_dodging = false
	hero.mp = hero.max_mp
	hero.melee_cooldown_timer = 0.0
	bar.pointer_on_ui = false
	bar.swap(bar.slots.find("block"), bar.slots.find("roll"))
	_check(bar.key_of("block") == "Space" and bar.key_of("roll") == "RMB", "moving Block to the spacebar puts Roll on the right button")
	Input.action_press("dodge")
	for i in 3: await get_tree().physics_frame
	_check(hero.is_blocking and not hero.is_dodging, "Space now guards")
	Input.action_release("dodge")
	for i in 3: await get_tree().physics_frame
	_check(not hero.is_blocking, "and letting go lowers the guard")
	Input.action_press("shoot_secondary")
	for i in 2: await get_tree().physics_frame
	Input.action_release("shoot_secondary")
	_check(hero.is_dodging, "the right button now rolls")
	await get_tree().create_timer(0.8).timeout
	var again := ActionBar.new()
	again.load_layout()
	_check(again.slots == bar.slots, "the layout is remembered")
	bar.pointer_on_ui = true
	Input.action_press("shoot")
	for i in 3: await get_tree().physics_frame
	_check(not hero.is_swinging, "a click on the bar is not an attack")
	Input.action_release("shoot")
	bar.pointer_on_ui = false
	bar.slots.assign(["attack", "block", "whirlwind", "roll", "health", "stamina"])
	bar.swap(0, 0)
	_check(before.size() == 6, "six abilities on the bar")
	# The special move sits on the middle mouse button
	hero.mp = hero.max_mp
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_MIDDLE
	wheel.pressed = true
	_check(bar.key_of("whirlwind") == "MMB" and wheel.is_action("ability"), "the special move is on the middle mouse button")
	Input.parse_input_event(wheel)
	for i in 4: await get_tree().physics_frame
	_check(hero.is_whirlwinding or hero.mp < hero.max_mp, "pressing it sets the move off")
	wheel = wheel.duplicate()
	wheel.pressed = false
	Input.parse_input_event(wheel)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	_check(not InputMap.event_is_action(key, "ability"), "Q does nothing any more")
	for i in 60: await get_tree().physics_frame

func _test_hud() -> void:
	var hud := SoulHUD.new()
	add_child(hud)
	await get_tree().process_frame
	var item := ItemGenerator.generate_item(5, 0, ItemData.Rarity.EPIC)
	StatBus.loot_acquired.emit(item, 1)
	StatBus.spawn_text.emit(Vector2.ZERO, "Bag is Full!", Color.RED, true)
	StatBus.spawn_text.emit(Vector2.ZERO, "Bag is Full!", Color.RED, true)
	StatBus.spawn_text.emit(Vector2.ZERO, "123!", Color.RED, true)
	_check(hud._feed.get_child_count() == 2, "loot and messages get one line each, damage numbers none")
	await get_tree().process_frame
	var line: Control = hud._feed.get_child(0)
	var at := line.position
	await get_tree().create_timer(1.5).timeout
	_check(is_instance_valid(line) and line.modulate.a == 1.0 and line.position == at, "after 1.5s the loot line is still there and has not moved")

	var slot: SoulHUD.HotbarSlot = hud._hotbar_slots[1]
	_check(slot._can_drop_data(Vector2.ZERO, {"ability_slot": 3}) and not slot._can_drop_data(Vector2.ZERO, {"is_equip": false, "idx": 0}) and not hud._hotbar_slots[6]._can_drop_data(Vector2.ZERO, {"ability_slot": 3}), "abilities drop on ability slots only")
	slot._drop_data(Vector2.ZERO, {"ability_slot": 3})
	_check(slot.key_tag.text == "RMB" and slot.badge.text == "Roll" and hud._hotbar_slots[3].badge.text == "Block", "dragging swaps the two slots on screen")
	hero.action_bar.swap(1, 3)

	hud.toggle_equipment()
	_check(hud._equip_modal.visible and not hud._equip_modal.vendor.visible, "the inventory key shows only the hero's own things")
	hud.toggle_equipment()
	hud.queue_free()

func _foes() -> Dictionary:
	var found := {}
	for foe: Node in get_tree().get_nodes_in_group("enemies"):
		if not foe.is_queued_for_deletion():
			found[foe.entity_id] = foe.scene_file_path
	return found

func _start_main() -> Node:
	var main: Node = load("res://src/Main.tscn").instantiate()
	add_child(main)
	for i in 6: await get_tree().physics_frame
	return main

## Explore, slay the boss, and only then go home with the embers; or die and lose them.
func _test_loop() -> void:
	SaveManager.clear_character(Camp.SLOT)
	Camp.forget()
	WorldManager.clear_session_state()
	WorldManager.enabled = true
	var main: Node = await _start_main()
	var walker := get_tree().get_first_node_in_group("player") as PlayerBase
	walker.debug_invulnerable = true
	var rooms := 0
	while not WorldManager.boss_arena_planned and rooms < 20:
		rooms += 1
		walker.global_position = Vector2(rooms * 256 + 128, 128)
		WorldManager.update_grid(walker.global_position)
		while not WorldManager._load_queue.is_empty(): await get_tree().process_frame
	var found := WorldManager.session_visited_rooms.size()
	_check(found == WorldManager.LAIR_ROOMS_FIRST, "the lair is found after %d rooms" % found)
	_check(not is_instance_valid(WorldManager.portal_instance), "no way home before the boss is dead")
	WorldManager.mark_elite_as_defeated()
	_check(WorldManager.embers == 1 and not is_instance_valid(WorldManager.portal_instance), "an elite gives an ember, but no exit")
	var steps := (WorldManager.lair - WorldManager.current_grid_pos).length()
	_check(steps >= 5.0 and steps < 12.0, "the lair is %.0f rooms away" % steps)
	WorldManager.mark_boss_as_defeated()
	_check(is_instance_valid(WorldManager.portal_instance) and WorldManager.embers == 11, "the dead boss opens the way home and leaves 10 embers")
	_check(WorldManager.rooms_to_lair() == WorldManager.LAIR_ROOMS_NEXT, "a richer lair waits further on")
	walker.global_position = WorldManager.portal_instance.global_position
	for i in 6: await get_tree().physics_frame
	_check(is_instance_valid(WorldManager.portal_instance) and WorldManager.embers == 11, "standing on the portal does not end the run")
	_check(WorldManager.portal_instance.is_in_reach_of(walker), "the portal can be used")
	WorldManager._on_session_fail_embers()
	_check(Camp.embers() == 0 and WorldManager.embers == 0, "death loses the embers")
	Camp.bring_home(11)
	Camp.forget()
	_check(Camp.embers() == 11 and Camp.stage() == 0, "embers brought home are saved, but do not feed the fire yet")
	var hp := walker.max_hp
	_check(Camp.build("hearth") and Camp.embers() == 5 and not Camp.build("hearth"), "embers pay for the hearth")
	_check(Camp.fed() == 6 and Camp.stage() == 1, "and the first ones spent light the fire")
	walker.recalculate_stats()
	_check(walker.max_hp > hp * 1.03, "a warm hearth means more health (%.0f to %.0f)" % [hp, walker.max_hp])
	Camp.bring_home(500)
	_check(CampFire.LOOKS.size() == Camp.STAGES.size() and CampFire.ART.get_height() % Camp.STAGES.size() == 0, "every stage of the fire has its look")
	for work: String in Camp.WORKS:
		while Camp.price(work) >= 0: Camp.build(work)
	_check(Camp.stage() == Camp.STAGES.size() - 1, "building everything makes it a bonfire")
	_check(Camp.kept_after_death(10) == 5 and Camp.starter_level() == 8 and Camp.starter_rarity() == ItemData.Rarity.EPIC, "everything at the camp can be built")
	SaveManager.clear_character("Warrior")
	Camp.forget()
	_check(Camp.rank("forge") == 3, "the camp survives the hero's death")
	var heir: PlayerBase = load("res://src/Player/Warrior.tscn").instantiate()
	add_child(heir)
	for i in 4: await get_tree().process_frame
	_check(heir.level == 8 and heir.inventory.equipment[0].rarity == ItemData.Rarity.EPIC and heir.talents.get_unspent_points() == 8, "the next hero starts with what the camp gives him")
	heir.free()
	SaveManager.clear_character(Camp.SLOT)
	Camp.forget()
	WorldManager.enabled = false
	main.free()
	for foe: Node in get_tree().get_nodes_in_group("enemies"): foe.free()
	WorldManager.clear_session_state()

## Every job has its own hero; the purse goes along when he changes.
func _test_jobs() -> void:
	for slot: String in Job.ALL: SaveManager.clear_character(slot)
	SaveManager.clear_character(Camp.SLOT)
	SaveManager.clear_character(Stash.SLOT)
	Camp.forget()
	Stash.forget()
	WorldManager.enabled = false
	_check(Camp.jobs().size() == (Job.ALL.size() if Job.test_all_jobs else 1), "%d jobs are known from the start" % Camp.jobs().size())
	Job.test_all_jobs = false
	for job: String in Job.ALL:
		StatBus.selected_character = job
		var man: PlayerBase = load("res://src/Player/Warrior.tscn").instantiate()
		add_child(man)
		for i in 4: await get_tree().process_frame
		man.global_position = Vector2(300, 300)
		var weapon: ItemData = man.inventory.equipment[0]
		_check(weapon != null and Job.can_use(job, weapon) and WeaponClass.kind_of(weapon) in Job.of(job)["weapons"], "%s starts with %s" % [job, weapon.name if weapon else "nothing"])
		_check((man.inventory.equipment[6] != null) == (job == "Warrior"), "only the Warrior starts with a shield (%s)" % job)
		for view: String in ["side", "down", "up"]:
			_check(ResourceLoader.exists(Job.art_dir(job) + "body_%s.png" % view) or DirAccess.get_files_at(Job.art_dir(job)).size() > 0, "%s is drawn from %s" % [job, view])
		var foe: EnemyBase = load("res://src/Enemies/Crab.tscn").instantiate()
		add_child(foe)
		foe.set_physics_process(false)
		foe.max_hp = 100000.0
		foe.hp = 100000.0
		var ranged: bool = WeaponClass.of(weapon).has("ranged")
		foe.global_position = man.global_position + (man.get_global_mouse_position() - man.global_position).normalized() * (90.0 if ranged else 18.0)
		Input.action_press("shoot")
		for i in 60: await get_tree().physics_frame
		Input.action_release("shoot")
		_check(foe.hp < 100000.0, "%s hurts a foe %s (%.0f)" % [job, "from afar" if ranged else "up close", 100000.0 - foe.hp])
		for i in 40: await get_tree().physics_frame
		foe.global_position = man.global_position + (man.get_global_mouse_position() - man.global_position).normalized() * 26.0
		foe.hp = 100000.0
		for i in 2: await get_tree().physics_frame # Until he stands there for the leap as well
		man.mp = man.max_mp
		man._calm = 0.0
		man.hp = man.max_hp
		man.perform_whirlwind()
		for i in 60: await get_tree().physics_frame
		_check(foe.hp < 100000.0 and man.mp < man.max_mp and not man.is_whirlwinding, "%s: %s hits (%.0f)" % [job, Job.of(job)["special"]["name"], 100000.0 - foe.hp])
		foe.free()
		man.free()
	StatBus.selected_character = Job.FIRST

	# The Assassin throws his daggers; in other hands they stab
	var dirk := _weapon("Steel Dirk")
	_check(not WeaponClass.of(dirk).has("ranged"), "a Warrior stabs with a dagger")
	StatBus.selected_character = "Assassin"
	_check(WeaponClass.of(dirk).has("thrown") and not WeaponClass.is_two_handed(dirk) and "throws per second" in WeaponClass.describe(dirk), "an Assassin throws it: %s" % WeaponClass.describe(dirk))
	var rate := func(kind: String) -> float: return WeaponClass.KINDS[kind]["damage"] / WeaponClass.KINDS[kind]["cooldown"]
	_check(rate.call("thrown dagger") < rate.call("dagger") * 0.95 and rate.call("thrown dagger") > rate.call("dagger") * 0.75, "distance costs it some damage (%.2f of stabbing)" % (rate.call("thrown dagger") / rate.call("dagger")))
	var old_kit := InventoryComponent.new()
	add_child(old_kit)
	old_kit._ensure_initialized()
	old_kit.equipment[0] = ItemGenerator.generate_item(9, 0, ItemData.Rarity.RARE, ItemData.ItemType.WEAPON, "Iron Broadsword")
	old_kit.deserialize_inventory(old_kit.serialize_inventory())
	var now_worn: ItemData = old_kit.equipment[0]
	_check(WeaponClass.kind_of(now_worn) == "dagger" and now_worn.rarity == ItemData.Rarity.RARE and now_worn.item_level == 9 and "Broadsword" in old_kit.bag[0]["item"].name, "an Assassin saved with a sword gets a dagger as good (%s) and keeps the sword in the bag" % now_worn.name)
	old_kit.free()
	var thrower: PlayerBase = load("res://src/Player/Warrior.tscn").instantiate()
	add_child(thrower)
	for i in 4: await get_tree().process_frame
	thrower.global_position = Vector2(300, 300)
	BulletManager.bullets.clear()
	Input.action_press("shoot")
	var seen := 0
	var empty_hand := false
	for i in 60:
		await get_tree().physics_frame
		for b in BulletManager.bullets:
			if b.spin > 0.0 and b.texture == thrower.avatar.weapon_sprite.texture:
				seen = maxi(seen, BulletManager.bullets.size())
		empty_hand = empty_hand or thrower.avatar.weapon_pivot.modulate.a == 0.0
	Input.action_release("shoot")
	for i in 30: await get_tree().physics_frame
	_check(seen > 0 and empty_hand and thrower.avatar.weapon_pivot.modulate.a == 1.0, "his dagger leaves the hand, flies, and the next one is drawn")
	thrower.free()
	StatBus.selected_character = Job.FIRST

	var bow := _weapon("Hunter's Shortbow")
	_check(Job.can_use("Druid", bow) and not Job.can_use("Warrior", bow), "bows are for the Druid")

	var camp: Node2D = load("res://src/UI/CharacterSelect.tscn").instantiate()
	add_child(camp)
	for i in 5: await get_tree().physics_frame
	var man: PlayerBase = camp.current_instance
	man.level = 6
	man.gold = Job.price() + 100
	var fire: CampFire = camp._camp_fire
	Camp.bring_home(100)
	camp._toggle(camp._fire_panel)
	camp._fire_panel._on_build("kettle")
	_check(fire._stage == 1 and not camp._fire_panel.visible, "the fire catches, and the window makes way to see it")
	camp._toggle(camp._fire_panel)
	camp._fire_panel._on_build("hearth")
	_check(fire._stage == 1 and camp._fire_panel.visible, "it stays open while the fire does not grow")
	camp._close_camp_modals()
	_check(not Job.can_learn("Druid", man), "gold alone does not buy a job")
	man.inventory.add_to_bag(load(Job.GEM), 1)
	camp._toggle(camp._job_panel)
	_check(camp._job_panel.visible and not camp._job_panel._cards["Druid"]["btn"].disabled, "with a LifeGem the Old Master teaches")
	camp._job_panel._on_pressed("Druid")
	_check("Druid" in Camp.jobs() and man.gold == 100 and Job.gems(man) == 0, "learning costs the gold and the gem")
	_check(Job.price() == Job.FIRST_PRICE + Job.PRICE_STEP, "the next job costs more")
	camp._job_panel._on_pressed("Druid")
	for i in 3: await get_tree().physics_frame
	man = camp.current_instance
	_check(Job.now() == "Druid" and man.level == 1 and man.gold == 100, "he is a level 1 Druid with the same purse (level %d, %dg)" % [man.level, int(man.gold)])
	man.level = 3
	camp._change_job("Warrior")
	for i in 3: await get_tree().physics_frame
	man = camp.current_instance
	_check(Job.now() == "Warrior" and man.level == 6 and man.gold == 100, "back as the level 6 Warrior")
	camp._change_job("Druid")
	for i in 3: await get_tree().physics_frame
	_check(camp.current_instance.level == 3, "the Druid kept his level 3")
	SaveManager.clear_character("Druid") # What death does
	_check(int(SaveManager.load_character("Warrior").get("level", 0)) == 6 and "Druid" in Camp.jobs(), "death takes only the hero that died")
	camp.free()
	StatBus.selected_character = Job.FIRST

func _test_coffer() -> void:
	SaveManager.clear_character(Stash.SLOT)
	Stash.forget()
	Camp.set_job(Job.FIRST)
	var camp: Node2D = load("res://src/UI/CharacterSelect.tscn").instantiate()
	add_child(camp)
	for i in 5: await get_tree().physics_frame
	var man: PlayerBase = camp.current_instance
	for spot: Node2D in [camp.coffer, camp.master, camp.gate]:
		var goal := spot.global_position + Vector2(0, 60)
		man.global_position = Vector2(867, 640) if spot != camp.gate else Vector2(867, 380)
		for i in 400:
			man.move_and_collide((goal - man.global_position).limit_length(4.0))
			if spot.is_in_reach_of(man): break
		_check(spot.is_in_reach_of(man), "the hero can walk to %s" % spot.title)
	man.inventory.clear_bag()
	var axe := _weapon("Iron Broadsword", 7)
	man.inventory.add_to_bag(axe)
	man.gold = 300
	camp.coffer.used.emit()
	var window: EquipmentModal = camp._camp_equip_modal
	var first: int = camp.coffer.body.frame
	await get_tree().create_timer(0.25).timeout
	var middle: int = camp.coffer.body.frame
	await get_tree().create_timer(0.6).timeout
	_check(first == 0 and middle > 0 and camp.coffer.body.frame == Coffer.FRAMES - 1, "the lid swings open (%d, %d, %d)" % [first, middle, camp.coffer.body.frame])
	_check(window.visible and window.coffer.visible and window.modulate.a > 0.95, "the coffer window opens")
	window.coffer.store(0)
	_check(man.inventory.bag[0]["item"] == null and Stash.tabs()[0][0]["item"] == axe, "an item goes into the coffer")
	Stash.forget()
	_check(Stash.tabs()[0][0]["item"] != null and Stash.tabs()[0][0]["item"].name == axe.name and Stash.tabs()[0][0]["item"].base_melee_damage == axe.base_melee_damage, "it is still there after loading")
	_check(Stash.tabs().size() == 1 and Stash.tab_price() == 250, "one tab to begin with")
	window.coffer._buy_tab()
	_check(Stash.tabs().size() == 2 and man.gold == 50 and Stash.tab_price() == 750, "the second tab costs 250g, the third 750g")
	window.coffer._buy_tab()
	_check(Stash.tabs().size() == 2, "no tab without the gold")
	window.coffer._show_tab(0)
	window.coffer.take(0)
	_check(man.inventory.bag[0]["item"] != null and Stash.tabs()[0][0]["item"] == null, "and comes out again")
	await _test_fit(window, "coffer")
	camp._close_camp_modals()
	await get_tree().create_timer(0.6).timeout
	_check(camp.coffer.body.frame == 0, "the lid falls shut")
	camp._toggle(camp._job_panel)
	await _test_fit(camp._job_panel, "job")
	var cards: Dictionary = camp._job_panel._cards
	var sizes := {}
	var gear := 0
	for job: String in cards:
		var c: Dictionary = cards[job]
		sizes[[c["card"].size, c["btn"].global_position - c["card"].global_position, c["special"].global_position - c["card"].global_position, c["emblem"].size]] = job
		gear += int(c["avatar"].weapon_pivot.visible or c["avatar"].shield_pivot.visible or c["avatar"]._armor_tier != "" or c["avatar"]._head_art != "head_hair")
		_check(c["special"].get_line_count() <= 2, "the words on the %s card fit" % job)
	_check(sizes.size() == 1 and gear == 0, "all job cards are laid out the same, and their figures wear nothing")
	camp._close_camp_modals()
	camp.free()
	SaveManager.clear_character(Stash.SLOT)
	Stash.forget()

## Every specialization says what it is for, in one line each.
func _test_specializations() -> void:
	for job: String in Job.ALL:
		var man := await _hero_of(job)
		var window := TalentTreeModal.new()
		add_child(window)
		window.bind_player(man)
		var fine := true
		for tab in 3:
			window._on_tab_selected(tab)
			for i in 2: await get_tree().process_frame
			fine = fine and window.size.x == window.custom_minimum_size.x and window.size.y <= 700.0 and window._about.all(func(l: Label) -> bool: return l.text.length() > 20 and l.text.length() < 100)
		_check(fine, "the talent window tells what each %s specialization is good at (%s)" % [job, window.size])
		window.free()
		man.free()
	StatBus.selected_character = Job.FIRST

func _test_fit(window: Control, what: String) -> void:
	for i in 3: await get_tree().process_frame
	_check(window.size.x <= 1728 and window.size.y <= 972, "the %s window fits the screen (%s)" % [what, window.size])

func _test_menus() -> void:
	WorldManager.delete_run()
	var start: Control = load("res://src/UI/StartScreen.tscn").instantiate()
	add_child(start)
	for i in 3: await get_tree().process_frame
	var words: Array = start._menu.get_children().filter(func(c: Node) -> bool: return c is Button).map(func(b: Button) -> String: return b.text)
	_check(words == ["Play", "Options", "Exit"], "the start screen has %s" % [words])
	start._on_options()
	_check(start._options.visible and not start._menu.visible, "options open")
	Settings.write("music", 0.0)
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "music can be turned off")
	Settings.write("music", 0.7)
	_check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "and on again")
	Camp.bring_home(4)
	start._options._on_erase()
	_check(Camp.embers() > 0, "one click does not erase anything")
	start._options._on_erase()
	_check(Camp.embers() == 0 and Camp.learned_jobs() == [Job.FIRST] and SaveManager.load_character("Warrior").is_empty(), "the second click erases all progress")
	start.free()

## Leaving and coming back finds the same world, with the same things done to it.
## Who stands in front of whom, and dungeon walls where the dungeon ends.
func _touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = get_window().get_final_transform() * at
	event.pressed = down
	Input.parse_input_event(event)
	await get_tree().process_frame

func _drag(finger: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = get_window().get_final_transform() * at
	Input.parse_input_event(event)
	await get_tree().process_frame

## Played with fingers only: walk, strike, aim, guard, roll, pick up, use the camp, and back to the mouse.
func _test_touch() -> void:
	var fighter: PlayerBase = load("res://src/Player/Warrior.tscn").instantiate()
	add_child(fighter)
	fighter.inventory.equipment[0] = _weapon("Iron Broadsword")
	var hud := SoulHUD.new()
	add_child(hud)
	for i in 3: await get_tree().physics_frame
	var touch := hud._touch
	_check(not TouchControls.on and not touch.visible and hud._bot_bar.visible, "with mouse and keyboard there are no touch buttons")
	await _touch(0, Vector2(900, 300), true)
	await _touch(0, Vector2(900, 300), false)
	for i in 2: await get_tree().process_frame
	_check(TouchControls.on and touch.visible and not hud._bot_bar.visible, "the first touch brings them up and hides the key bar")
	_check(TouchControls.say("Gear  [I]") == "Gear" and TouchControls.say("Click to trade") == "Tap to trade", "hints speak of tapping, not of keys")

	var rects: Array[Rect2] = [touch.use_rect()]
	for spot: Array in touch.buttons().values():
		rects.append(Rect2(spot[0] - Vector2.ONE * spot[1], Vector2.ONE * spot[1] * 2.0))
	var clash := false
	for i in rects.size():
		clash = clash or not Rect2(Vector2.ZERO, touch.size).encloses(rects[i])
		for k in i:
			clash = clash or rects[i].intersects(rects[k])
	_check(not clash, "all touch buttons are on the screen and none covers another")

	var start := fighter.global_position
	await _touch(0, Vector2(200, 800), true)
	await _drag(0, Vector2(300, 800))
	for i in 12: await get_tree().physics_frame
	_check(fighter.global_position.x > start.x + 5.0 and absf(fighter.global_position.y - start.y) < 1.0, "the stick walks him")
	var attack: Vector2 = touch.buttons()["attack"][0]
	await _touch(1, attack, true)
	await _drag(1, attack + Vector2(0, -70))
	for i in 3: await get_tree().physics_frame
	_check(fighter.is_swinging and (fighter.aim_point() - fighter.global_position).normalized().distance_to(Vector2.UP) < 0.01, "a second finger strikes meanwhile, and dragging it aims")
	await _touch(1, attack, false)
	await _touch(0, Vector2(300, 800), false)
	await get_tree().create_timer(0.8).timeout
	_check(fighter.velocity == Vector2.ZERO and not fighter.is_swinging, "lifting both ends it")
	var foe := Node2D.new()
	foe.add_to_group("enemies")
	add_child(foe)
	foe.global_position = fighter.global_position + Vector2(-40, 10)
	_check(fighter.aim_point().distance_to(foe.global_position) < 0.1, "without dragging he strikes at the nearest foe")
	foe.free()
	await _touch(2, touch.buttons()["block"][0], true)
	for i in 3: await get_tree().physics_frame
	_check(fighter.is_blocking, "holding Block guards")
	await _touch(2, touch.buttons()["block"][0], false)
	for i in 3: await get_tree().physics_frame
	_check(not fighter.is_blocking, "and letting go lowers the guard")
	fighter.mp = fighter.max_mp
	await _touch(2, touch.buttons()["roll"][0], true)
	await _touch(2, touch.buttons()["roll"][0], false)
	for i in 2: await get_tree().physics_frame
	_check(fighter.is_dodging, "a tap on Roll rolls")
	await get_tree().create_timer(0.8).timeout

	fighter.inventory.clear_bag()
	var drop: DroppedItem = load("res://src/Items/DroppedItem.tscn").instantiate()
	add_child(drop)
	drop.setup_item(ItemGenerator.generate_item(4))
	drop.global_position = fighter.global_position + Vector2(18, 0)
	for i in 2: await get_tree().process_frame
	_check(TouchControls.offered == drop and touch.use_words()[0] == "Pick up", "what lies in reach gets a button")
	await _touch(0, touch.use_rect().get_center(), true)
	await _touch(0, touch.use_rect().get_center(), false)
	_check(fighter.inventory.get_used_bag_count() == 1, "and the button picks it up")

	await _touch(0, touch.buttons()["gear"][0], true)
	await _touch(0, touch.buttons()["gear"][0], false)
	_check(hud._equip_modal.visible and get_tree().paused, "the gear button opens the bag")
	await get_tree().process_frame
	_check(not touch.visible, "the touch buttons make way for the window")
	hud._close_all_modals()
	await get_tree().process_frame
	var key := InputEventKey.new()
	key.keycode = KEY_W
	key.pressed = true
	await get_tree().create_timer(0.1).timeout
	Input.parse_input_event(key)
	for i in 2: await get_tree().process_frame
	_check(not TouchControls.on and hud._bot_bar.visible and not touch.visible, "a key press brings the key bar back")
	key.pressed = false
	Input.parse_input_event(key)

	var options: OptionsPanel = hud._options_modal
	Settings.write("mobile", "auto")
	options._show_mobile("auto")
	options._mobile_btn.pressed.emit()
	for i in 2: await get_tree().process_frame
	_check(Settings.read("mobile") == "on" and TouchControls.on and touch.visible and not hud._bot_bar.visible, "mobile mode can be switched on in the options")
	key.pressed = true
	Input.parse_input_event(key)
	await get_tree().process_frame
	key.pressed = false
	Input.parse_input_event(key)
	_check(TouchControls.on, "and then stays on, whatever key is pressed")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = get_window().get_final_transform() * (touch.buttons()["attack"][0] as Vector2)
	click.global_position = click.position
	Input.parse_input_event(click)
	for i in 3: await get_tree().physics_frame
	_check(fighter.is_swinging, "a mouse can press its buttons")
	var release := click.duplicate() as InputEventMouseButton
	release.pressed = false
	Input.parse_input_event(release)
	start = fighter.global_position
	Input.action_press("move_right")
	for i in 60: await get_tree().physics_frame
	Input.action_release("move_right")
	_check(fighter.global_position.x > start.x + 5.0, "and the keys still walk him")
	options._mobile_btn.pressed.emit()
	await _touch(0, Vector2(900, 300), true)
	await _touch(0, Vector2(900, 300), false)
	_check(Settings.read("mobile") == "off" and not TouchControls.on and hud._bot_bar.visible, "switched off, a touch does not bring it back")
	options._mobile_btn.pressed.emit()
	_check(Settings.read("mobile") == "auto" and not TouchControls.on, "and the third press makes it automatic again")
	hud.free()
	fighter.free()

	var camp: Node2D = load("res://src/UI/CharacterSelect.tscn").instantiate()
	add_child(camp)
	for i in 5: await get_tree().physics_frame
	var walker: PlayerBase = camp.current_instance
	var arms: WarriorAvatar = walker.avatar
	var on_back := true
	for look: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
		arms.face(look)
		on_back = on_back and (arms.weapon_pivot.get_index() < arms.body_sprite.get_index()) == (look != Vector2.UP)
	_check(arms.sheathed and on_back, "at the camp his weapon hangs on his back")
	var stick: TouchControls = camp.find_children("*", "TouchControls", true, false)[0]
	walker.global_position = camp.coffer.global_position + Vector2(-40, 60)
	await _touch(0, Vector2(1000, 200), true)
	await _touch(0, Vector2(1000, 200), false)
	for i in 3: await get_tree().process_frame
	_check(stick.visible and stick.buttons().is_empty() and TouchControls.offered == camp.coffer, "the camp needs the stick and the use button only")
	await _touch(0, stick.use_rect().get_center(), true)
	await _touch(0, stick.use_rect().get_center(), false)
	_check(camp._camp_equip_modal.coffer.visible and camp._camp_equip_modal.visible, "which opens the coffer")
	camp._close_camp_modals()
	walker.inventory.clear_bag()
	walker.inventory.add_to_bag(ItemGenerator.generate_item(3), 1)
	camp._open_camp_trade(get_tree().get_first_node_in_group("vendors"))
	for i in 2: await get_tree().process_frame
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.double_click = true
	camp._camp_equip_modal._bag_buttons[0].gui_input.emit(tap)
	_check(camp._camp_equip_modal.vendor.pile.size() == 1, "a double tap at the dealer puts an item on the pile")
	_check(TouchControls.say(EquipmentModal.COFFER_HINT) == "Double-Tap to move, or drag", "and the hints say so")
	camp._close_camp_modals()
	stick._set_on(false)
	camp.free()

	var missing: Array[String] = []
	for job: String in Job.ALL:
		for tab in TalentBook.tabs(job).size():
			if Job.emblem(job, tab) == null:
				missing.append("%s %d" % [job, tab])
	_check(missing.is_empty(), "every job has an emblem for each specialization %s" % str(missing))

func _test_depth(walker: PlayerBase) -> void:
	var layout := WorldManager.layout
	var behind := 0
	var bad := 0
	var stones := 0
	for pos: Vector2i in WorldManager.active_chunks:
		var room: WorldChunk = WorldManager.active_chunks[pos]
		for x in range(2, 14):
			for y in range(3, 14):
				if behind < 60 and layout.is_floor(pos, x, y - 1) and layout.is_floor(pos, x, y - 2) and not layout.is_floor(pos, x, y) and not layout.is_floor(pos, x - 1, y) and not layout.is_floor(pos, x + 1, y):
					var top := room.global_position.y + y * 16.0
					walker.global_position = Vector2(room.global_position.x + x * 16.0 + 8.0, top - 10.0)
					var stop := walker.move_and_collide(Vector2(0, 40))
					var shoved := absf(walker.global_position.x - room.global_position.x - x * 16.0 - 8.0) > 0.5
					if shoved or stop and stop.get_collider() != room.static_body:
						continue # A crate, a tree or a foe was in the way
					behind += 1
					if walker.global_position.y > top + WallTop.DEPTH or walker.global_position.y < top - 1.0:
						bad += 1
						print("  Wall at %s in room %s of world %d: he stopped at %.1f, %s" % [Vector2i(x, y), pos, layout.world_seed, walker.global_position.y - top, stop.get_collider() if stop else "nothing"])
		if not layout.is_open_country(pos):
			continue
		for i in 16:
			for spot: Array in [[Vector2i.LEFT, 0, i], [Vector2i.RIGHT, 15, i], [Vector2i.UP, i, 0], [Vector2i.DOWN, i, 15]]:
				if not layout.is_open_country(pos + spot[0]):
					stones += 1
					bad += int(room._stone_layer.get_cell_source_id(Vector2i(spot[1], spot[2]) * 2) < 0)
	_check(behind > 20 and bad == 0, "he can step behind %d wall tops, and is hidden by them" % behind)
	_check(stones >= 16, "the outer wall of the dungeon is all dungeon stone (%d cells)" % stones)

func _test_run() -> void:
	WorldManager.clear_session_state()
	_check(not WorldManager.has_saved_run() and not WorldManager.load_run(), "no run to continue yet")
	WorldManager.enabled = true
	var main: Node = await _start_main()
	var walker := get_tree().get_first_node_in_group("player") as PlayerBase
	walker.set_physics_process(false)
	var seed_before := WorldManager.world_seed
	# Straight out to the fields, room by room
	var out := Vector2i.ZERO
	while not WorldManager.layout.is_open_country(out):
		out.x += 1
	for x in range(1, out.x + 1):
		walker.global_position = Vector2(x * 256 + 128, 128)
		WorldManager.update_grid(walker.global_position)
		while not WorldManager._load_queue.is_empty(): await get_tree().process_frame
	_check(WorldManager.current_biome.display_name == "Grassy Fields" and out.x >= 5, "%d rooms east the fields begin" % out.x)
	var chunk: WorldChunk = WorldManager.active_chunks[out]
	var trees := 0
	for pos: Vector2i in WorldManager.active_chunks:
		trees += WorldManager.active_chunks[pos]._scenery.size()
	_check(chunk.biome == WorldManager.current_biome and trees > 0, "there are trees and rocks (%d)" % trees)
	_test_depth(walker)
	walker.global_position = chunk.find_closest_floor_pos(walker.global_position)
	for i in 3: await get_tree().physics_frame

	var victims: Array[String] = []
	for foe: Node in get_tree().get_nodes_in_group("enemies"):
		if WorldManager.active_chunks.has(Vector2i((foe.global_position / 256.0).floor())) and victims.size() < 4:
			victims.append(foe.entity_id)
			foe.player_ref = walker
			foe._die()
	var crate_id := ""
	var crate_chunk := Vector2i.ZERO
	for pos: Vector2i in WorldManager.active_chunks:
		for child: Node in WorldManager.active_chunks[pos].get_children():
			if child is BreakableObject and crate_id == "" and maxi(absi(pos.x - out.x), absi(pos.y - out.y)) <= WorldManager.ACTIVE_RADIUS:
				child.break_object()
				crate_id = WorldManager.active_chunks[pos].internal_state["broken_decorations"].back()
				crate_chunk = pos
	for i in 3: await get_tree().physics_frame
	walker.gold = 777
	walker.hp = 41.0
	var stood := walker.global_position
	var rooms := WorldManager.session_visited_rooms.duplicate()
	var tiles: Array = chunk.map_layer.get_used_cells().map(func(c: Vector2i) -> Vector2i: return chunk.map_layer.get_cell_atlas_coords(c))
	var things: Array = chunk._scenery.map(func(t: Scenery) -> Vector2: return t.position)
	var began := Time.get_ticks_usec()
	WorldManager.save_run()
	var took := (Time.get_ticks_usec() - began) / 1000.0
	_check(took < 16.0, "saving the run takes %.1f ms" % took)
	main.free()
	for foe: Node in get_tree().get_nodes_in_group("enemies"): foe.free()
	WorldManager.leave_world()
	_check(WorldManager.world_seed != seed_before, "a new world is ready for the next run")

	_check(WorldManager.load_run() and WorldManager.world_seed == seed_before, "the run comes back with its seed")
	main = await _start_main()
	walker = get_tree().get_first_node_in_group("player") as PlayerBase
	walker.set_physics_process(false)
	_check(walker.global_position.distance_to(stood) < 24.0 and walker.gold == 777 and walker.hp < 60.0, "the hero stands where he stood, with his gold and wounds (%.0f px, %d gold, %.0f hp)" % [walker.global_position.distance_to(stood), walker.gold, walker.hp])
	chunk = WorldManager.active_chunks[out]
	_check(tiles == chunk.map_layer.get_used_cells().map(func(c: Vector2i) -> Vector2i: return chunk.map_layer.get_cell_atlas_coords(c)) and things == chunk._scenery.map(func(t: Scenery) -> Vector2: return t.position), "ground and trees are the same")
	_check(rooms == WorldManager.session_visited_rooms, "the map remembers his %d rooms" % rooms.size())
	var back := _foes()
	_check(victims.size() == 4 and not back.is_empty() and victims.all(func(id: String) -> bool: return not back.has(id)), "the dead stay dead, %d others live" % back.size())
	var gone := true
	for child: Node in WorldManager.active_chunks[crate_chunk].get_children():
		if child is BreakableObject and "deco_%d_%d" % [int(child.position.x) / 16, int(child.position.y) / 16] == crate_id:
			gone = false
	_check(crate_id != "" and gone, "the broken crate stays broken")
	_check(WorldManager._resume.is_empty() and WorldManager.current_biome.display_name == "Grassy Fields", "the run goes on in the fields")

	WorldManager._reset_session()
	_check(WorldManager.has_saved_run(), "leaving keeps the run")
	WorldManager.clear_session_state()
	_check(not WorldManager.has_saved_run(), "ending the run deletes it")
	WorldManager.enabled = false
	main.free()

func _spend_all(tal: TalentComponent) -> void:
	var again := true
	while again:
		again = false
		for id: String in tal.defs():
			while tal.learn_talent(id):
				again = true

## Points are scarce, the top talents exclude each other, and forgetting costs gold.
func _test_talents() -> void:
	var tal := TalentComponent.new()
	add_child(tal)
	var cost := 0
	for def: Dictionary in tal.defs().values():
		cost += int(def["max_rank"])
	tal.sync_level(99)
	for key: String in TalentComponent.FIRSTS:
		_check(tal.award_first(key) and not tal.award_first(key), "the first %s gives a point, the second does not" % TalentComponent.FIRSTS[key])
	_check(tal.get_total_available_points() == 24 and cost == 63, "a finished hero has %d points, the whole tree costs %d" % [tal.get_total_available_points(), cost])
	_check([1, 9, 10, 11, 12, 30, 31].map(func(l: int) -> int: return TalentComponent.points_for_level(l)) == [1, 9, 10, 10, 11, 20, 20], "a point per level up to 10, then every second level up to 30")
	_spend_all(tal)
	var tops := ["endless_cyclone", "aegis_of_kings", "war_banner"].filter(func(id: String) -> bool: return tal.get_rank(id) > 0)
	_check(tal.get_unspent_points() == 0 and tops.size() == 1, "spending everything leaves one top talent %s" % [tops])
	var copy := TalentComponent.new()
	add_child(copy)
	copy.deserialize_talents(JSON.parse_string(JSON.stringify(tal.serialize_talents())), 99)
	_check(copy.ranks == tal.ranks and copy.firsts == tal.firsts, "talents and firsts survive saving")
	tal.ranks = {"iron_might": 5, "keen_edge": 3, "vital_blood": 5}
	tal.firsts.clear()
	copy.deserialize_talents(tal.serialize_talents(), 9)
	_check(copy.get_total_spent() == 0 and copy.get_unspent_points() == 9, "an old build with too many points is handed back")
	copy.deserialize_talents({"book": 2, "ranks": {"shield_wall": 1, "stalwart_guard": 3}}, 9)
	_check(copy.get_total_spent() == 4 and copy.get_unspent_points() == 5, "a build that fits is kept")
	copy.deserialize_talents({"ranks": {"shield_wall": 1, "stalwart_guard": 3}, "firsts": ["minotaur"]}, 9)
	_check(copy.get_total_spent() == 0 and copy.get_unspent_points() == 10, "a build from the old shared tree gets every point back")
	copy.deserialize_talents({"book": 2, "ranks": {"endless_cyclone": 1, "war_banner": 1}}, 30)
	_check(copy.get_total_spent() == 0, "a build with two top talents is handed back")
	tal.free()
	copy.free()

	hero.talents.ranks.clear()
	hero.talents.firsts.clear()
	for path: String in ["res://src/Enemies/EliteCrab.tscn", "res://src/Enemies/EliteScorpion.tscn", "res://src/Bosses/Minotaur.tscn"]:
		for i in 2:
			var foe: EnemyBase = load(path).instantiate()
			add_child(foe)
			foe.player_ref = hero
			foe._grant_exp_to_player()
			foe.free()
	_check(hero.talents.firsts == ["elite_crab", "elite_scorpion", "minotaur"], "elites and the boss count as firsts %s" % [hero.talents.firsts])

	hero.level = 9
	hero.talents.sync_level(9)
	hero.talents.learn_talent("iron_might")
	hero.talents.learn_talent("iron_might")
	hero.gold = 150
	var window := EquipmentModal.new()
	add_child(window)
	window.bind_player(hero)
	var npc := VendorNPC.new()
	add_child(npc)
	window.set_merchant(npc)
	window.refresh_all()
	var v := window.vendor
	v._on_respec_pressed()
	_check(hero.talents.get_total_spent() == 2 and hero.gold == 150, "one click does not forget anything yet")
	v._on_respec_pressed()
	_check(hero.talents.get_total_spent() == 0 and hero.gold == 50, "the second click forgets 2 points for 100 gold")
	hero.talents.learn_talent("iron_might")
	hero.talents.learn_talent("iron_might")
	window.refresh_all()
	v._on_respec_pressed()
	v._on_respec_pressed()
	_check(v._respec_btn.disabled and hero.talents.get_total_spent() == 2 and hero.gold == 50, "without the gold he keeps his talents")
	window.free()
	npc.free()
	hero.talents.firsts.clear()

## The camp is the one place with a merchant. Click him.
func _test_camp() -> void:
	_check(get_tree().get_nodes_in_group("vendors").is_empty(), "no merchant outside the camp")
	var camp: Node2D = load("res://src/UI/CharacterSelect.tscn").instantiate()
	add_child(camp)
	for i in 5: await get_tree().physics_frame
	var walker: PlayerBase = camp.current_instance
	var npc := get_tree().get_first_node_in_group("vendors") as VendorNPC
	var window: EquipmentModal = camp._camp_equip_modal
	camp._camp_fire.use()
	_check(camp._fire_panel.visible, "using the fire opens it")
	camp._close_camp_modals()
	var fire: CampFire = camp._camp_fire
	var grown := fire._stage
	var card: Control = camp.ui_root.find_children("*", "InteractPrompt", true, false)[0]
	for stage in CampFire.LOOKS.size():
		fire._stage = stage
		walker.global_position = fire.global_position + Vector2(0, 110)
		for i in 30: await get_tree().process_frame
		var feet := InteractPrompt.to_ui(walker, walker.global_position).y
		_check(card.visible and card.get_global_rect().end.y < feet - 90.0 and card.global_position.y > camp._camp_banner_lbl.get_global_rect().end.y, "the sign of %s is above the fire, clear of the hero and the bar at the top" % fire.prompt()[0])
	fire._stage = grown
	for spot: Node2D in get_tree().get_nodes_in_group("prompts"):
		var others := get_tree().get_nodes_in_group("prompts").filter(func(o: Node2D) -> bool: return o != spot and o.is_clickable_at(spot.global_position))
		_check(spot.is_clickable_at(spot.global_position) and others.is_empty(), "a click on %s hits it alone" % spot.prompt()[0])
	var goal := npc.global_position + Vector2(40, 130)
	for i in 400:
		walker.move_and_collide((goal - walker.global_position).limit_length(4.0))
	_check(walker.global_position.distance_to(goal) < 5.0 and npc.is_in_reach_of(walker), "the hero can walk from the fire to the merchant (%.0f px off)" % walker.global_position.distance_to(goal))
	# The pointer cannot be moved here, so he comes to the pointer
	var home := npc.global_position
	camp.set_process(false) # The camera would glide after the hero and take the pointer along
	camp.get_node("Camera2D").position_smoothing_enabled = false
	for i in 2: await get_tree().physics_frame
	npc.global_position = walker.get_global_mouse_position() + Vector2(0, 40)
	walker.global_position = npc.global_position + Vector2(40, 130)
	for i in 2: await get_tree().physics_frame
	await get_tree().process_frame # Real clicks arrive between physics steps, too
	Input.action_press("shoot")
	for i in 3: await get_tree().physics_frame
	Input.action_release("shoot")
	_check(window.visible and window.vendor.visible and not walker.is_swinging, "a click on the merchant opens the trade")
	camp._close_camp_modals()
	npc.global_position = home
	camp.set_process(true)
	camp._toggle_camp_equipment()
	_check(window.visible and not window.vendor.visible, "the gear key shows only the hero's own things")
	camp._close_camp_modals()
	camp.free()

## Every kind of gear carries only the stats that suit it, and its name says which.
func _test_item_stats() -> void:
	var wrong := {}
	var suffixes := {}
	for i in 6000:
		var item := ItemGenerator.generate_item(1 + i % 20, 0, i % 5)
		var allowed: Array = ItemGenerator.SLOT_STATS[int(item.type)]
		for stat: String in item.stats:
			if item.stats[stat] != 0 and not stat in allowed and not (stat == "def" and ArmorWeight.of(item) > 0): # Heavier boots protect, too
				wrong["%s on %s" % [stat, item.name]] = true
		if (item.crit_bonus > 0.0 and not "crit" in allowed) or (item.block_bonus > 0.0 and not "block" in allowed) or (item.base_melee_damage > 0.0 and not "melee" in allowed):
			wrong[item.name] = true
		for suffix: Dictionary in ItemGenerator.SUFFIXES:
			if item.name.ends_with(suffix["name"]):
				suffixes[suffix["name"]] = true
				for stat: String in suffix["stats"]:
					if (item.crit_bonus if stat == "crit" else (item.block_bonus if stat == "block" else item.stats[stat])) <= 0.0:
						wrong["no %s on %s" % [stat, item.name]] = true
	_check(wrong.is_empty(), "6000 items carry only fitting stats %s" % str(wrong.keys().slice(0, 4)))
	_check(suffixes.size() == ItemGenerator.SUFFIXES.size(), "all %d suffixes turn up" % suffixes.size())

	var boots := InventoryComponent.pack_item(ItemGenerator.generate_item(11, 0, 3, ItemData.ItemType.SHOES, "Winged Sabatons"))
	var now := InventoryComponent.unpack_item(boots)
	boots.erase("even_stamina")
	var once: float = boots["stats"]["max_mp"]
	_check(now.stats["max_mp"] == once and is_equal_approx(InventoryComponent.unpack_item(boots).stats["max_mp"], roundf(once / 2.8)), "stamina on gear from older saves is brought in line")

func _test_balance() -> void:
	hero.talents.ranks.clear()
	# What giving up the shield buys, at the same level and rarity
	for level: int in [1, 6, 15]:
		hero.level = level
		hero.apply_level_growth()
		for rarity in 5:
			var rates := {}
			var one: Array[float] = []
			var two: Array[float] = []
			var far: Array[float] = []
			for run in 1000:
				var item := ItemGenerator.generate_item(level, 0, rarity, ItemData.ItemType.WEAPON)
				var bare: Array[ItemData] = [item, null, null, null, null, null, ItemGenerator.generate_item(level, 0, rarity, ItemData.ItemType.OFFHAND), null]
				var rate: float = hero.compute_stats(bare)["damage_per_second"]
				if WeaponClass.of(item).has("ranged"): # Not for the Warrior, and he would have no shield
					far.append(hero.compute_stats([item, null, null, null, null, null, null, null] as Array[ItemData])["damage_per_second"])
					continue
				(two if WeaponClass.is_two_handed(item) else one).append(rate)
				rates[WeaponClass.kind_of(item)] = rates.get(WeaponClass.kind_of(item), []) + [rate]
			var mean := func(list: Array) -> float: return list.reduce(func(a: float, b: float) -> float: return a + b) / list.size()
			var weakest_two := INF
			var strongest_one := 0.0
			var text := ""
			for kind: String in rates:
				var m: float = mean.call(rates[kind])
				text += " %s %.0f" % [kind, m]
				if WeaponClass.KINDS[kind]["two_handed"]:
					weakest_two = minf(weakest_two, m)
				else:
					strongest_one = maxf(strongest_one, m)
			var wins := 0
			for a in one:
				for b in two:
					wins += int(b > a)
			var share := 100.0 * wins / (one.size() * two.size())
			_check(rates.size() == 6 and weakest_two > strongest_one * 1.25 and share > 90.0,
				"Lv %d %s: two-handed does %.2fx the damage of one-handed + shield, and wins %.0f%% of pairs |%s" % [level, ItemData.get_rarity_name(rarity), mean.call(two) / mean.call(one), share, text])
			var safety: float = mean.call(far) / mean.call(one)
			_check(safety > 0.75 and safety < 1.1, "  shooting from afar does %.2fx the damage of one-handed" % safety)
	for level: int in [1, 4, 7, 10, 15]:
		# Foes grow with what a hero of their level has learned, so he has to have learned it
		hero.talents.ranks = {"iron_might": mini(5, level / 2), "keen_edge": clampi((level - 7) / 2, 0, 3)}
		hero.level = level
		hero.apply_level_growth()
		var hits := {}
		for path in ["res://src/Enemies/Crab.tscn", "res://src/Enemies/EliteCrab.tscn", "res://src/Bosses/Minotaur.tscn"]:
			var foe: EnemyBase = load(path).instantiate()
			foe.level = level
			foe.position = Vector2(9000, 0)
			add_child(foe)
			hits[path] = foe
		var swings := {} # By weapon kind
		var health := 0.0
		var hurt := 0.0
		for run in 120:
			for slot in 8:
				var type: int = [ItemData.ItemType.WEAPON, ItemData.ItemType.ARMOR, ItemData.ItemType.SHOES, ItemData.ItemType.SCROLL, ItemData.ItemType.ARTIFACT, ItemData.ItemType.HELMET, ItemData.ItemType.OFFHAND, ItemData.ItemType.RING][slot]
				var worn := slot == 0 or slot == 6 or level > 1
				hero.inventory.equipment[slot] = ItemGenerator.generate_item(level, 0, ItemData.Rarity.COMMON if level == 1 else ItemData.Rarity.UNCOMMON, type) if worn else null
			hero.recalculate_stats()
			var kind := WeaponClass.kind_of(hero.inventory.equipment[0])
			if WeaponClass.KINDS[kind].has("ranged"): continue
			swings[kind] = swings.get(kind, []) + [hero.hit_damage * 1.07 * (1.0 + hero.total_crit_chance * (hero.total_crit_damage - 1.0))]
			health += hero.max_hp
			hurt += 20.0 * hits["res://src/Enemies/Crab.tscn"].damage_multiplier * hero._armor_factor()
		var to_die := health / hurt
		var hits_with := {}
		for kind: String in swings:
			var per_hit: float = swings[kind].reduce(func(a: float, b: float) -> float: return a + b) / swings[kind].size()
			hits_with[kind] = hits.values().map(func(f: EnemyBase) -> float: return snappedf(f.max_hp / per_hit, 0.1))
		print("  Lv %d: hits to kill crab / elite / boss: dagger %s, sword %s, hammer %s | crab shots to die %.0f" % [level, hits_with.get("dagger"), hits_with.get("sword"), hits_with.get("hammer"), to_die])
		var fair := to_die > 8.0 and to_die < 30.0
		for kind: String in hits_with:
			# A heavy blow may fell a crab outright, but never an elite
			fair = fair and hits_with[kind][0] > (0.7 if WeaponClass.KINDS[kind]["two_handed"] else 1.0) and hits_with[kind][0] < 6.0 and hits_with[kind][1] > 4.0
		_check(fair and hits_with["sword"][0] >= 2.0, "level %d fights are neither one-hit nor endless with any weapon" % level)
		for f: Node in hits.values(): f.free()

## Every AudioManager call in the project must name a sound that exists.
func _test_sounds() -> void:
	var bad: Array[String] = []
	var call_re := RegEx.create_from_string("AudioManager\\.(\\w+)\\(([^\\n]*)")
	var name_re := RegEx.create_from_string("\"(\\w+)\"")
	for path in _scripts("res://src"):
		for m in call_re.search_all(FileAccess.get_file_as_string(path)):
			if not AudioManager.has_method(m.get_string(1)):
				bad.append(path + ": " + m.get_string(1))
			elif m.get_string(1) in ["play", "play_at"]:
				for n in name_re.search_all(m.get_string(2).replace("[\"sound\"]", "")):
					if not AudioManager.SFX.has(n.get_string(1)):
						bad.append(path + ": " + n.get_string(1))
	for kind: String in WeaponClass.KINDS:
		if not AudioManager.SFX.has(WeaponClass.KINDS[kind]["sound"]):
			bad.append("no swing sound for " + kind)
	for sound: String in AudioManager._streams:
		if AudioManager._streams[sound].has(null):
			bad.append("missing file for " + sound)
	_check(bad.is_empty(), "every sound that is played exists %s" % [bad])
	# Whatever is heard over and over must not sound the same twice running
	var dull: Array[String] = []
	var often: Array[String] = ["hit", "step", "roll", "leap", "vanish", "tackle", "blink", "enemy_shoot", "elite_shoot"]
	for kind: String in WeaponClass.KINDS:
		often.append(WeaponClass.KINDS[kind]["sound"])
	for sound in often:
		var heard := {}
		var last: AudioStream = null
		for i in 40:
			var next: AudioStream = AudioManager._next_variant(sound)
			if next == last:
				dull.append(sound)
			last = next
			heard[next] = true
		if heard.size() < 3 or float(AudioManager.SFX[sound].get("pitch", 0.05)) < 0.07:
			dull.append(sound)
	_check(dull.is_empty(), "shots, swings and steps never sound the same twice in a row %s" % [dull])

func _scripts(dir: String) -> Array[String]:
	var found: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			found.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		found.append_array(_scripts(dir + "/" + d))
	return found

## The words and numbers of all 18 specializations.
func _test_talent_book() -> void:
	var code := ""
	for path: String in ["res://src/Player/PlayerBase.gd", "res://src/Player/SpecialMoves.gd", "res://src/Player/InventoryComponent.gd"]:
		code += FileAccess.get_file_as_string(path)
	var wrong: Array[String] = []
	var used := {}
	for job: String in Job.ALL:
		var names := {}
		for tab: Dictionary in TalentBook.tabs(job):
			names[tab["name"]] = true
			if tab["talents"].size() != 7:
				wrong.append("%s has %d talents" % [tab["name"], tab["talents"].size()])
		var tree := TalentBook.tree(job)
		if tree.size() != 21 or names.size() != 3:
			wrong.append("%s: %d talents" % [job, tree.size()])
		var cost := 0
		for id: String in tree:
			var def: Dictionary = tree[id]
			cost += int(def["max_rank"])
			if not ResourceLoader.exists(def["icon"]):
				wrong.append("%s: no icon %s" % [id, def["icon"]])
			if Job.builds_up(job) and "stamina" in str(def["desc"]).to_lower():
				wrong.append("%s speaks of stamina" % id)
			for key: String in def["fx"]:
				used[key] = true
				if not TalentBook.FX.has(key):
					wrong.append("%s: unknown effect %s" % [id, key])
		if cost < 59 or cost > 63:
			wrong.append("%s costs %d points" % [job, cost])
	for key: String in TalentBook.FX:
		if not used.has(key):
			wrong.append("no talent uses " + key)
		if not ('fx("%s")' % key in code or 'fx.call("%s")' % key in code or key in ["att", "def", "spd", "agility", "vit", "spirit"]):
			wrong.append("nothing reads " + key)
	_check(wrong.is_empty(), "18 specializations, every talent has an icon and does something %s" % str(wrong))

func _hero_of(job: String, ranks := {}, fresh := true) -> PlayerBase:
	if fresh:
		SaveManager.clear_character(job)
	StatBus.selected_character = job
	var man: PlayerBase = load("res://src/Player/Warrior.tscn").instantiate()
	add_child(man)
	for i in 4: await get_tree().process_frame
	man.global_position = Vector2(300, 300)
	man.talents.ranks = ranks.duplicate()
	man.recalculate_stats()
	man.hp = man.max_hp
	return man

## Practice targets stay where they stand, however hard they are hit.
func _physics_process(_delta: float) -> void:
	for foe: Node2D in get_tree().get_nodes_in_group("pinned"):
		foe.global_position = foe.get_meta("at")

func _dummy(at: Vector2, health := 100000.0) -> EnemyBase:
	var foe: EnemyBase = load("res://src/Enemies/Crab.tscn").instantiate()
	add_child(foe)
	foe.global_position = at
	foe.set_meta("at", at)
	foe.add_to_group("pinned")
	foe.speed = 0.0
	foe.fire_rate = 9999.0
	foe.fire_timer = 9999.0
	foe.max_hp = health
	foe.hp = health
	return foe

## Stamina refills slowly; rage and bloodlust have to be earned.
func _test_bars() -> void:
	WorldManager.enabled = false
	var man := await _hero_of("Warrior")
	_check(man.mp == man.max_mp and is_equal_approx(man.stamina_per_second(), 4.75), "a Warrior starts rested and gets %.2f stamina a second" % man.stamina_per_second())
	man.free()
	for job: String in ["Barbarian", "Assassin"]:
		man = await _hero_of(job)
		var bar := Job.bar_name()
		_check(man.mp == 0.0 and man.can_roll(), "a %s starts without %s and can still roll" % [job, bar])
		man.perform_whirlwind()
		_check(not man.is_whirlwinding, "without %s no %s" % [bar, Job.of(job)["special"]["name"]])
		var foe := _dummy(man.global_position + (man.get_global_mouse_position() - man.global_position).normalized() * 22.0)
		var time := 0.0
		Input.action_press("shoot")
		while man.mp < man.special_cost() and time < 10.0:
			await get_tree().physics_frame
			time += 1.0 / 60.0
		Input.action_release("shoot")
		_check(time > 1.5 and time < 6.0, "%s: %.1fs of fighting pays for %s" % [job, time, Job.of(job)["special"]["name"]])
		while man.is_swinging: await get_tree().process_frame
		var before := man.mp
		man.take_damage(man.max_hp * 0.2, man.global_position + Vector2(9, 0), false)
		_check((man.mp > before) == (job == "Barbarian"), "being hurt %s a %s" % ["enrages" if job == "Barbarian" else "gives nothing to", job])
		before = man.mp
		man._calm = 100.0
		for i in 60: await get_tree().process_frame
		_check(man.mp < before, "%s fades after the fight" % bar)
		man.mp = 0.0
		man.inventory.clear_bag()
		man.inventory.add_to_bag(load("res://src/Items/consumables/StaminaPotion_Small.tres"), 1)
		man.drink_potion(false)
		_check(man.mp >= 25.0, "a stamina potion gives %d %s" % [int(man.mp), bar])
		foe.free()
		man.free()
	StatBus.selected_character = Job.FIRST

## Each of the 18 top talents, on living targets.
func _test_top_talents(jobs: Array) -> void:
	for job: String in jobs:
		for tab in 3:
			var top: String = TalentBook.BOOK[job][tab]["talents"][6][0]
			var man := await _hero_of(job, {top: 1})
			_check(man.talents.fx("damage") == 0.0 and man.talents.get_rank(top) == 1, "%s %s: %s" % [TalentBook.BOOK[job][tab]["name"], job, TalentBook.BOOK[job][tab]["talents"][6][1]])
			man.set_process_unhandled_input(false)
			var way := (man.get_global_mouse_position() - man.global_position).normalized()
			var near := _dummy(man.global_position + way * 26.0)
			var far := _dummy(man.global_position + way * 85.0)
			var side := _dummy(man.global_position - way * 40.0)
			for i in 3: await get_tree().physics_frame
			man.mp = man.max_mp
			man._calm = 0.0
			match top:
				"endless_cyclone":
					man.perform_whirlwind()
					for i in 40: await get_tree().physics_frame
					var one: float = near.hp
					for i in 20: await get_tree().physics_frame
					var first: float = one - near.hp
					man.whirlwind_cooldown_timer = 0.0
					man.mp = man.max_mp
					man.perform_whirlwind()
					for i in 30: await get_tree().physics_frame
					_check(first > 0.0 and man.moves.cyclone_strength == 2 and man.moves.cyclone_time > 2.0, "  spins on after the cast, and a second cast makes it strength %d" % man.moves.cyclone_strength)
					for i in 200: await get_tree().physics_frame
					_check(man.moves.cyclone_time <= 0.0 and man.moves.cyclone_strength == 0, "  and dies down in the end")
				"aegis_of_kings":
					BulletManager.bullets.clear()
					BulletManager.spawn_bullet(man.global_position + Vector2(60, 0), Vector2.RIGHT, 1.0, false)
					man.perform_whirlwind()
					var left := BulletManager.bullets.size()
					for i in 40: await get_tree().physics_frame
					var bare := 50.0 * man._armor_factor()
					man.iframe_timer = 0.0
					man.hp = man.max_hp
					man.take_damage(50.0, man.global_position + Vector2.LEFT * 9.0, false)
					_check(left == 0 and man.max_hp - man.hp < bare * 0.55 and man.block_arc == 360.0, "  clears the air of shots and blocks from every side (%.0f of %.0f)" % [man.max_hp - man.hp, bare])
				"war_banner":
					var plain := man._situation(near)
					man.perform_whirlwind()
					man.hp = 50.0
					for i in 60: await get_tree().physics_frame
					var there := man._situation(near)
					var healed := man.hp > 52.0
					man.global_position += Vector2(200, 0)
					for i in 50: await get_tree().physics_frame
					_check(there > plain + 0.2 and healed and man._situation(near) < there, "  stronger and healing near it, not far from it")
				"heartseeker", "great_fireball":
					Input.action_press("shoot")
					for i in 9: await get_tree().physics_frame
					Input.action_release("shoot")
					for i in 60: await get_tree().physics_frame
					var tap: float = 100000.0 - near.hp
					near.hp = 100000.0
					far.hp = 100000.0
					Input.action_press("shoot")
					for i in 90: await get_tree().physics_frame
					var waited: bool = near.hp == 100000.0
					Input.action_release("shoot")
					for i in 60: await get_tree().physics_frame
					var full: float = 100000.0 - near.hp
					_check(tap > 0.0 and waited and full > tap * 1.9, "  a tap does %.0f, a full charge %.0f" % [tap, full])
					if top == "heartseeker":
						_check(far.hp < 100000.0, "  and goes through to the next")
				"grasping_roots":
					man.perform_whirlwind()
					for i in 30: await get_tree().physics_frame
					_check(near._hold_time > 0.0 and side._hold_time > 0.0, "  holds foes before and behind him")
				"rain_of_thorns":
					man.perform_whirlwind()
					for i in 60: await get_tree().physics_frame
					var at: float = near.hp + far.hp + side.hp
					var there: Vector2 = (get_tree().root.find_children("*", "SpellZone", true, false) + [null])[0].global_position
					near.set_meta("at", there)
					for i in 60: await get_tree().physics_frame
					_check(near.hp + far.hp + side.hp < at, "  thorns keep falling where he aimed")
				"red_harvest":
					far.set_meta("at", man.global_position - way * 150.0)
					for i in 2: await get_tree().physics_frame
					near.hp = 5.0
					man.perform_whirlwind()
					for i in 40: await get_tree().physics_frame
					_check(man.mp >= man.max_mp - 1.0 and man.whirlwind_cooldown_timer < 0.9, "  a kill pays the bloodlust back (%d)" % int(man.mp))
				"twin_shade":
					man.perform_whirlwind()
					for i in 30: await get_tree().physics_frame
					var at: float = near.hp + far.hp + side.hp
					for i in 90: await get_tree().physics_frame
					_check(near.hp + far.hp + side.hp < at, "  his shade fights on alone")
					for i in 160: await get_tree().physics_frame
					_check(get_tree().get_nodes_in_group("helpers").is_empty(), "  and is gone after 4 seconds")
				"fan_of_knives":
					far.set_meta("at", man.global_position - way * 150.0)
					for i in 2: await get_tree().physics_frame
					var most := 0
					man.perform_whirlwind()
					for i in 30:
						await get_tree().physics_frame
						most = maxi(most, BulletManager.bullets.size())
					_check(most >= 8 and near.hp < 100000.0, "  daggers fly every way (%d in the air)" % most)
				"mountains_wrath":
					man.perform_whirlwind()
					for i in 70: await get_tree().physics_frame
					_check(far.hp < 100000.0 and far._hold_time > 0.0, "  the later waves reach and stun one 85 px away")
				"savage_leap":
					var from := man.global_position
					near.set_meta("at", from + (man.aim_point() - from).limit_length(150.0) + Vector2(12, 0))
					man.perform_whirlwind()
					for i in 60: await get_tree().physics_frame
					_check(man.global_position.distance_to(from) > 20.0 or man.get_global_mouse_position().distance_to(from) < 25.0, "  he jumped %d px" % int(man.global_position.distance_to(from)))
					_check(near.hp < 100000.0 and man.avatar.position.y == -1.0 and man.collision_mask & PlayerBase.ENEMY_LAYER != 0, "  and came down hard, on both feet")
				"grim_harvest":
					man.perform_whirlwind()
					for i in 12: await get_tree().physics_frame
					var souls := BulletManager.bullets.filter(func(b: Variant) -> bool: return b.homing > 0.0).size()
					var at: float = far.hp
					for i in 90: await get_tree().physics_frame
					_check(souls >= 2 and (far.hp < at or near.hp < 100000.0), "  %d souls hunt" % souls)
				"raise_the_dead":
					man.perform_whirlwind()
					for i in 30: await get_tree().physics_frame
					var at: float = near.hp + far.hp + side.hp
					var risen := get_tree().get_nodes_in_group("helpers").size()
					for i in 90: await get_tree().physics_frame
					_check(risen == 3 and near.hp + far.hp + side.hp < at, "  nobody dies, so %d spirits fight for him" % risen)
					await _test_skeletons(man, near, side, far)
				"plague_cloud":
					man.perform_whirlwind()
					for i in 40: await get_tree().physics_frame
					var at: float = near.hp
					for i in 60: await get_tree().physics_frame
					_check(near.hp < at and near._slow_by >= 0.5, "  the cloud rots and slows")
				"absolute_zero":
					man.perform_whirlwind()
					for i in 20: await get_tree().physics_frame
					_check(near.brittle and side.brittle and man._situation(near) >= 1.25, "  everything around her is frozen and brittle")
					for i in 130: await get_tree().physics_frame
					_check(not near.brittle, "  and thaws after 2 seconds")
				"tempest":
					man.perform_whirlwind()
					for i in 45: await get_tree().physics_frame
					var at: float = near.hp + far.hp + side.hp
					for i in 90: await get_tree().physics_frame
					_check(near.hp + far.hp + side.hp < at, "  lightning keeps striking")
				"wrath_and_fury":
					pass # _test_dual_wield
				_:
					_check(false, "  nobody checks %s" % top)
			for foe in [near, far, side]:
				if is_instance_valid(foe): foe.free()
			BulletManager.bullets.clear()
			for zone: Node in get_tree().root.find_children("*", "SpellZone", true, false) + get_tree().get_nodes_in_group("helpers"):
				zone.free()
			man.free()
	StatBus.selected_character = Job.FIRST

func _dead(what: String) -> Array[Node]:
	return get_tree().get_nodes_in_group("helpers").filter(func(h: HeroHelper) -> bool: return h.kind == what)

func _harvest_now(man: PlayerBase) -> void:
	man.mp = man.max_mp
	man.whirlwind_cooldown_timer = 0.0
	man.is_whirlwinding = false
	man.perform_whirlwind()
	for i in 50: await get_tree().physics_frame

## Whoever Soul Harvest kills gets up again on his side.
func _test_skeletons(man: PlayerBase, near: EnemyBase, side: EnemyBase, far: EnemyBase) -> void:
	man.total_crit_chance = 0.0
	side.set_meta("at", man.global_position + Vector2(500, 500))
	near.set_meta("at", man.global_position + Vector2(30, 0))
	near.hp = 1.0
	for h: HeroHelper in _dead("ghost"): h._wait = 9.0 # Or they would be quicker than him
	for i in 2: await get_tree().physics_frame
	await _harvest_now(man)
	_check(_dead("skeleton").size() == 1 and _dead("ghost").size() == 2, "  one slain is one skeleton, and it takes the place of a spirit")
	var at: float = far.hp
	far.set_meta("at", man.global_position + Vector2(70, 0))
	for h in _dead("ghost"): h.free()
	for i in 120: await get_tree().physics_frame
	_check(far.hp < at, "  it fights")
	man.total_crit_chance = 1.0
	var prey: Array[EnemyBase] = []
	for i in 4:
		prey.append(_dummy(man.global_position + Vector2.from_angle(i * 1.5) * 30.0, 1.0))
	for i in 2: await get_tree().physics_frame
	await _harvest_now(man)
	_check(_dead("archer").size() == 3 and _dead("skeleton").size() == 1, "  critical kills raise three archers at most, and the swordsman stays")
	man.total_crit_chance = 0.0
	for i in 4:
		prey.append(_dummy(man.global_position + Vector2.from_angle(i * 1.5) * 30.0, 1.0))
	for h: HeroHelper in _dead("archer") + _dead("skeleton"): h._wait = 9.0
	for i in 2: await get_tree().physics_frame
	await _harvest_now(man)
	_check(_dead("archer").size() == 3 and _dead("skeleton").size() == 3 and _dead("ghost").is_empty(), "  plain kills fill up three swordsmen besides the three archers")
	for h in _dead("skeleton"): h.free()
	for h: HeroHelper in _dead("archer"): h._wait = 0.0
	man.total_crit_chance = 1.0
	for foe in prey:
		if is_instance_valid(foe): foe.free()
	far.set_meta("at", man.global_position + Vector2(20, 110))
	BulletManager.bullets.clear()
	var arrows := 0
	for i in 70:
		await get_tree().physics_frame
		arrows = maxi(arrows, BulletManager.bullets.filter(func(b: BulletManager.Bullet) -> bool: return b.is_player_bullet and b.glow.a == 0.0).size())
	_check(arrows > 0, "  who shoot arrows")
	await _harvest_now(man)
	_check(_dead("archer").size() == 3 and _dead("ghost").is_empty(), "  and no spirit takes the place of a skeleton")
	# They draw the enemies off him, catch their shots, and break
	BulletManager.bullets.clear()
	var bait: HeroHelper = _dead("archer")[0]
	side.set_meta("at", bait.global_position + Vector2(40, 0))
	side.hp = 100000.0
	for i in 45:
		side.set_meta("at", bait.global_position + Vector2(40, 0))
		await get_tree().physics_frame
	_check(side.target() is HeroHelper, "  a foe beside one goes for him, not for his master")
	side.add_to_group("bosses")
	side._bait = side._find_bait()
	_check(side.target() == man, "  but a boss does not")
	side.remove_from_group("bosses")
	BulletManager.bullets.clear()
	man.hp = man.max_hp
	BulletManager.spawn_bullet(bait.global_position + Vector2(3, 0), Vector2.LEFT, 10.0, false, 2.0, 5.0)
	for i in 3: await get_tree().physics_frame
	_check(bait.hp < bait.max_hp and man.hp == man.max_hp, "  he catches a shot (%.0f of %.0f left)" % [bait.hp, bait.max_hp])
	bait._safe = 0.0
	bait.take_damage(1000000.0)
	_check(_dead("archer").size() == 2 and not side.target() is HeroHelper or side.target() != bait, "  and breaks, which makes room for another")
	for i in 40: await get_tree().physics_frame
	_check(not is_instance_valid(bait), "  his bones are gone soon after")
	for h: HeroHelper in _dead("archer"): h._age = 29.4
	for i in 45: await get_tree().physics_frame
	_check(_dead("archer").is_empty(), "  after 30 seconds they fall apart")

func _test_small_effects() -> void:
	var man := await _hero_of("Sorceress", {"ignite": 3, "forked_lightning": 3, "bitter_cold": 3})
	var foe := _dummy(man.global_position + Vector2(60, 0))
	var other := _dummy(man.global_position + Vector2(60, 40))
	man._land_hit(foe, man._wielded(), false)
	var struck: float = 100000.0 - foe.hp
	_check(other.hp < 100000.0 and foe._slow_by > 0.3, "lightning forks to the next foe, and the cold slows")
	for i in 220: await get_tree().physics_frame
	var burnt: float = 100000.0 - foe.hp - struck
	_check(burnt > struck * 0.18 and burnt < struck * 0.30 and foe._dot_time <= 0.0, "a burn adds %.0f%% over time" % (100.0 * burnt / struck))
	foe.hp = 1.0
	foe.bleed(50.0, Color.RED)
	var slain := man.slain_count
	for i in 40: await get_tree().physics_frame
	_check(man.slain_count == slain + 1, "a foe that burns to death counts as slain")
	other.free()
	man.free()
	StatBus.selected_character = Job.FIRST

## The Druid springs back from where he aims, and has no guard at all.
func _test_leap() -> void:
	var man := await _hero_of("Druid", {"heartseeker": 1})
	var hud: SoulHUD = load("res://src/UI/SoulHUD.tscn").instantiate()
	add_child(hud)
	for i in 4: await get_tree().process_frame
	Input.action_press("shoot")
	for i in 40: await get_tree().physics_frame
	var drawn := man._charge
	var from := man.global_position
	var aim := (man.aim_point() - from).normalized()
	man.mp = man.max_mp
	Input.action_press("move_right" if aim.x >= 0.0 else "move_left") # Even while he walks at the enemy
	Input.action_press("dodge")
	for i in 2: await get_tree().physics_frame
	Input.action_release("dodge")
	var highest := 0.0
	for i in 20:
		await get_tree().physics_frame
		highest = minf(highest, man.avatar.position.y)
	var kept := man._charge
	_check(man.is_dodging and man.facing.dot(aim) > 0.9 and highest < -10.0 and is_equal_approx(man.mp, man.max_mp - 30.0), "the Druid leaps %d px high, still facing the enemy" % -highest)
	Input.action_release("move_right"); Input.action_release("move_left")
	man.hp = man.max_hp
	man.take_damage(50.0, from, false)
	for i in 10: await get_tree().physics_frame
	var way := man.global_position - from
	_check(way.normalized().dot(-aim) > 0.95 and way.length() > 60.0 and man.hp == man.max_hp and man.avatar.position.y == WarriorAvatar.REST_Y, "  %d px straight back, unhurt, and is on the ground again" % way.length())
	_check(drawn > 0.3 and kept >= drawn and man._charge >= kept, "  with the bow still drawn (%.2f, %.2f, %.2f)" % [drawn, kept, man._charge])
	Input.action_release("shoot")
	for i in 30: await get_tree().physics_frame
	Input.action_press("shoot_secondary")
	for i in 3: await get_tree().physics_frame
	_check(not man.is_blocking and man.parry_window_timer <= 0.0, "the right button raises no guard")
	Input.action_release("shoot_secondary")
	hud._refresh_hotbar()
	hud._update_hotbar_states()
	var bar := hud._hotbar_slots
	_check(bar[1].icon.texture == null and bar[1].badge.text == "" and bar[1]._get_drag_data(Vector2.ZERO) == null and bar[3].tooltip_text.begins_with("Leap"), "his bar shows a free key and Leap")
	TouchControls.on = true
	_check(not hud._touch.buttons().has("block") and hud._touch._look_of("roll", man)["text"] in ["Leap", "%.1fs" % man.roll_cooldown_timer], "on a phone there is no guard button")
	StatBus.selected_character = "Warrior"
	_check(hud._touch.buttons().has("block") and ActionBar.info("roll")["name"] == "Roll", "the Warrior keeps his block and his roll")
	TouchControls.on = false
	hud.free()
	man.free()
	StatBus.selected_character = Job.FIRST

## Every job gets out of harm's way in its own manner.
func _test_escapes() -> void:
	var ids := {}
	for job: String in Job.ALL:
		ids[Escape.id(job)] = Escape.of(job)["name"]
	_check(ids.size() == 6, "six jobs, six escapes: %s" % ", ".join(ids.values()))

	# The Assassin is gone for a second, walks where he likes, and nobody knows where he is
	var man := await _hero_of("Assassin")
	var foe := _dummy(man.global_position + Vector2(40, 0))
	foe.fire_timer = 0.2
	foe.fire_rate = 0.2
	Input.action_press("move_right")
	man._dodge_toward(Vector2.RIGHT)
	var from := man.global_position
	for i in 50: await get_tree().physics_frame
	man.take_damage(50.0, from, false)
	var shots := BulletManager.bullets.filter(func(b: BulletManager.Bullet) -> bool: return not b.is_player_bullet).size()
	_check(man.is_hidden() and man.hp == man.max_hp and man.avatar.rig_root.modulate.a < 0.5 and shots == 0 and foe.fire_timer > 0.0, "the Assassin is out of sight for most of a second, and no one shoots at him")
	_check(man.global_position.x - from.x > 70.0, "  %d px further, straight through the enemy" % (man.global_position.x - from.x))
	for i in 15: await get_tree().physics_frame
	Input.action_release("move_right")
	_check(not man.is_dodging and man.avatar.rig_root.modulate.a == 1.0 and not man.can_roll(), "  then he is back, and has to wait")
	for i in 30: await get_tree().physics_frame
	man.iframe_timer = 0.0
	man.take_damage(1.0, from, false)
	_check(man.hp < man.max_hp or man.talents.fx("evade") > 0.0, "  and can be hurt")
	man.free()
	foe.free()
	BulletManager.bullets.clear()

	# The Barbarian shoves them aside. It only hurts with the talent, and a boss stops him
	var reach := {}
	for learned: bool in [false, true]:
		man = await _hero_of("Barbarian", {"crushing_roll": 1} if learned else {})
		foe = _dummy(man.global_position + Vector2(40, 2))
		from = man.global_position
		man._perform_dodge(Vector2.RIGHT)
		var shoved := false
		for i in 40:
			await get_tree().physics_frame
			shoved = shoved or foe._stagger_timer > 0.1
		_check((foe.hp < 100000.0) == learned and shoved, "a tackle %s (%.0f) and shoves" % ["hurts with Bone Breaker" if learned else "does not hurt", 100000.0 - foe.hp])
		reach[learned] = man.global_position.x - from.x
		foe.free()
		man.free()
	_check(reach[false] > 95.0, "  and carries him %d px" % reach[false])
	man = await _hero_of("Barbarian")
	foe = _dummy(man.global_position + Vector2(70, 0))
	foe.add_to_group("bosses")
	from = man.global_position
	man._perform_dodge(Vector2.RIGHT)
	for i in 30: await get_tree().physics_frame
	_check(not man.is_dodging and man.global_position.x < foe.global_position.x - 15.0, "  but a boss stops him after %d px" % (man.global_position.x - from.x))
	foe.free()
	man.free()

	# The Necromancer drifts about as a lich, and may come back early
	man = await _hero_of("Necromancer")
	from = man.global_position
	Input.action_press("move_right")
	man._dodge_toward(Vector2.RIGHT)
	for i in 90: await get_tree().physics_frame
	man.take_damage(50.0, from, false)
	var far := man.global_position.x - from.x
	_check(man.is_dodging and man.hp == man.max_hp and man.avatar.lich_sprite.visible and not man.avatar.body_sprite.visible and far > 50.0 and far < man.move_speed * 1.5 * 0.7, "the Necromancer floats %d px in 1.5 seconds as a lich, unhurt" % far)
	Input.action_press("dodge")
	for i in 2: await get_tree().physics_frame
	Input.action_release("dodge")
	_check(not man.is_dodging and not man.avatar.lich_sprite.visible and man.avatar.body_sprite.visible and man.roll_cooldown_timer > 2.5, "  and returns to his body when he wants to")
	Input.action_release("move_right")
	man.free()

	# The Sorceress is somewhere else at once, and sooner ready again
	man = await _hero_of("Sorceress")
	from = man.global_position
	man._perform_dodge(Vector2.RIGHT)
	far = man.global_position.x - from.x
	_check(absf(far - 85.0) < 3.0 and is_equal_approx(man.mp, man.max_mp - 25.0), "the Sorceress blinks %d px at once" % far)
	man.take_damage(50.0, from, false)
	var unhurt := man.hp == man.max_hp
	for i in 30: await get_tree().physics_frame
	man.take_damage(50.0, from, false)
	_check(unhurt and man.hp < man.max_hp and not man.is_dodging and man.camera.offset.length() < 2.0, "  safe at first, but not after half a second")
	for i in 40: await get_tree().physics_frame
	_check(man.can_roll(), "  and can blink again after 1.2 seconds")
	man.free()
	StatBus.selected_character = Job.FIRST

## The plain Shadow Step is for one foe; the Fan of Knives is for all of them.
func _test_backstab() -> void:
	for fan: bool in [false, true]:
		var man := await _hero_of("Assassin", {"fan_of_knives": 1} if fan else {})
		man.set_process_unhandled_input(false)
		var way := (man.aim_point() - man.global_position).normalized()
		var goal := _dummy(man.global_position + way * 110.0)
		var beside := [_dummy(goal.global_position + way.orthogonal() * 24.0), _dummy(goal.global_position - way.orthogonal() * 24.0), _dummy(goal.global_position + way * 30.0)]
		for i in 3: await get_tree().physics_frame
		man.mp = man.max_mp
		man.perform_whirlwind()
		for i in 40: await get_tree().physics_frame
		var hurt := beside.filter(func(foe: EnemyBase) -> bool: return foe.hp < foe.max_hp).size() + int(goal.hp < goal.max_hp)
		_check(hurt == (4 if fan else 1), "%s hits %d of 4 foes" % ["Fan of Knives" if fan else "the plain Shadow Step", hurt])
		if not fan: # The one he goes for is gone before the blade falls
			for foe: EnemyBase in beside:
				foe.set_meta("at", man.global_position - way * 300.0)
			var last := _dummy(man.global_position + way * 60.0)
			goal.set_meta("at", man.global_position - way * 300.0)
			for i in 3: await get_tree().physics_frame
			man.whirlwind_cooldown_timer = 0.0
			man.mp = man.max_mp
			man.perform_whirlwind()
			last.free()
			for i in 40: await get_tree().physics_frame
			_check(not man.is_whirlwinding, "  and it ends well when that foe is already gone")
		man.free()
		for foe in get_tree().get_nodes_in_group("pinned"):
			foe.free()
	StatBus.selected_character = Job.FIRST

## The tankier the slower, the faster the flimsier, and nobody wears what is too heavy for him.
func _test_armor_weight() -> void:
	var bases := {} # By weight, one of every kind
	for tmpl: Dictionary in ItemGenerator.BASE_TEMPLATES:
		if int(tmpl["slot"]) in [ItemData.ItemType.ARMOR, ItemData.ItemType.HELMET, ItemData.ItemType.SHOES]:
			var key := "%d/%d" % [tmpl["weight"], tmpl["slot"]]
			bases[key] = bases.get(key, 0) + 1
	_check(bases.size() == 9 and bases.values().min() >= 2, "chest, helmet and boots come in light, medium and heavy, two of each")

	var man := await _hero_of("Barbarian")
	var sets: Array[Dictionary] = []
	for weight in 3:
		for type: int in [ItemData.ItemType.ARMOR, ItemData.ItemType.HELMET, ItemData.ItemType.SHOES]:
			var piece := ItemGenerator.generate_item(10, 0, ItemData.Rarity.COMMON, type, ItemGenerator.strongest(type, weight))
			if ArmorWeight.of(piece) != weight or not ArmorWeight.NAMES[weight] in piece.description or ArmorWeight.describe(piece) == "":
				_check(false, "%s says that it is %s" % [piece.name, ArmorWeight.NAMES[weight]])
			man.inventory.equipment[InventoryComponent.slot_index_for_type(type)] = piece
		man.recalculate_stats()
		sets.append({"pace": man.move_speed, "tempo": man.atk_speed_mult, "power": man.base_melee_damage, "wait": man.roll_wait, "takes": man.max_hp / man._armor_factor()})
	for i in 2:
		_check(sets[i]["pace"] > sets[i + 1]["pace"] * 1.05 and sets[i]["tempo"] > sets[i + 1]["tempo"] and sets[i]["wait"] < sets[i + 1]["wait"] and sets[i + 1]["takes"] > sets[i]["takes"] * 1.15,
			"%s armor is faster than %s (%.0f and %.0f) but he can take less (%.0f and %.0f)" % [ArmorWeight.NAMES[i].to_lower(), ArmorWeight.NAMES[i + 1].to_lower(), sets[i]["pace"], sets[i + 1]["pace"], sets[i]["takes"], sets[i + 1]["takes"]])
	_check(sets[0]["power"] > sets[1]["power"] * 1.05 and is_equal_approx(sets[1]["power"], sets[2]["power"]), "light armor also hits harder")
	man.free()

	for job: String in Job.ALL:
		man = await _hero_of(job)
		var bags := man.inventory
		var most := Job.armor()
		var right := true
		for weight in 3:
			var plate := ItemGenerator.generate_item(5, 0, 2, ItemData.ItemType.ARMOR, ItemGenerator.strongest(ItemData.ItemType.ARMOR, weight))
			right = right and (bags.equip_problem(plate) == "") == (weight <= most) and ("Too heavy" in bags.equip_problem(plate)) == (weight > most)
		_check(right, "%s wears %s armor at most" % [job, ArmorWeight.NAMES[most].to_lower()])
		# An old save, where everybody wore plate
		var old := ItemGenerator.generate_item(12, 0, ItemData.Rarity.EPIC, ItemData.ItemType.ARMOR, "Sovereign Plate Cuirass")
		bags.equipment[1] = old
		bags.bag[3] = {"item": null, "count": 0}
		var saved: Dictionary = bags.serialize_inventory()
		bags.deserialize_inventory(saved)
		var now: ItemData = bags.equipment[1]
		var kept: bool = bags.bag.any(func(cell: Dictionary) -> bool: return cell["item"] != null and cell["item"].name == old.name)
		_check(ArmorWeight.of(now) == most and now.rarity == old.rarity and now.item_level == 12 and kept == (most < 2), "  and an old save keeps its plate, %s" % ("worn" if most == 2 else "in the bag, with %s in its place" % now.name))
		man.free()
	StatBus.selected_character = Job.FIRST

## The blow that kills him ends before the world does.
func _test_death_blow() -> void:
	var man := await _hero_of("Warrior")
	var foe := _dummy(man.global_position + Vector2(20, 0))
	var order := []
	StatBus.session_fail.disconnect(WorldManager._on_session_fail)
	var zone := Telegraph.circle(60.0)
	var gone := func() -> void:
		order.append("gone")
		remove_child(zone) # As when the death screen takes over
	StatBus.session_fail.connect(gone)
	zone.by = foe
	zone.damage = 1000000.0
	zone.time = 0.05
	zone.struck.connect(func() -> void: order.append("struck" if zone.is_inside_tree() else "broken"))
	add_child(zone)
	zone.global_position = man.global_position
	zone.look_around()
	for i in 12: await get_tree().physics_frame
	_check(order == ["struck", "gone"], "a telegraphed blow that kills him is over before the world goes %s" % [order])
	StatBus.session_fail.disconnect(gone)
	StatBus.session_fail.connect(WorldManager._on_session_fail)
	zone.free()
	foe.free()

func _test_power_items() -> void:
	var seen := {}
	var with := [0, 0, 0, 0, 0]
	var all := [0, 0, 0, 0, 0]
	var wrong := []
	for i in 6000:
		var type: int = [ItemData.ItemType.SCROLL, ItemData.ItemType.ARTIFACT, -1][i % 3]
		var item := ItemGenerator.generate_item(8, 0, i / 3 % 5, type)
		if not item.type in [ItemData.ItemType.SCROLL, ItemData.ItemType.ARTIFACT]:
			if item.power != "": wrong.append(item.name)
			continue
		all[item.rarity] += 1
		if item.power == "": continue
		with[item.rarity] += 1
		seen[item.power] = true
		var book: Dictionary = Power.BOOK[item.power]
		if book["on"] != item.type or book["from"] > item.rarity or not item.name.begins_with(book["word"]) or InventoryComponent.unpack_item(InventoryComponent.pack_item(item)).power != item.power:
			wrong.append(item.name)
	_check(wrong.is_empty() and seen.size() == Power.BOOK.size(), "all %d powers turn up, only where they belong, and are saved %s" % [seen.size(), wrong.slice(0, 3)])
	_check(with[0] == 0 and with[1] < all[1] * 0.35 and with[3] == all[3] and with[4] == all[4], "the rarer a talisman or trinket, the likelier a power (%s of %s)" % [with, all])

## A hero with one power and nothing else of note.
func _hero_with(job: String, power: String) -> PlayerBase:
	var man := await _hero_of(job)
	var type: int = Power.BOOK[power]["on"]
	man.inventory.equipment[InventoryComponent.slot_index_for_type(type)] = ItemGenerator.generate_item(1, 0, ItemData.Rarity.EPIC, type, "", job, power)
	man.recalculate_stats()
	man.hp = man.max_hp
	man.total_crit_chance = 0.0
	man.iframe_timer = 0.0
	return man

func _test_powers() -> void:
	WorldManager.enabled = false
	# What is the same in every job
	for job: String in Job.ALL:
		var man := await _hero_with(job, "echo")
		var foe := _dummy(man.global_position + Vector2(300, 0))
		man.talents.ranks.clear()
		BulletManager.bullets.clear()
		var shoots: bool = WeaponClass.of(man.inventory.equipment[0]).has("ranged")
		var counts := []
		for n in 4:
			if shoots:
				BulletManager.bullets.clear()
				await man._loose()
				counts.append(BulletManager.bullets.size())
			else:
				var aim := (man.aim_point() - man.global_position).normalized()
				foe.set_meta("at", man.global_position + aim * 22.0)
				foe.hp = foe.max_hp
				for i in 3: await get_tree().physics_frame
				var hits := [0]
				var count := func(_at: Vector2, _text: String, _color: Color, _big: bool) -> void: hits[0] += 1
				StatBus.spawn_text.connect(count)
				await man._swing_sword()
				for i in 15: await get_tree().physics_frame
				StatBus.spawn_text.disconnect(count)
				counts.append(hits[0])
		_check(counts == [1, 1, 1, 2], "%s: every fourth attack is doubled %s" % [job, counts])
		foe.free()
		man.free()
		BulletManager.bullets.clear()

		man = await _hero_with(job, "volatile")
		foe = _dummy(man.global_position + Vector2(25, 0))
		for i in 2: await get_tree().physics_frame
		man._perform_dodge(Vector2.LEFT)
		for i in 30: await get_tree().physics_frame
		_check(foe.hp < foe.max_hp, "  the ground he leaves bursts")
		foe.free()
		man.free()

		man = await _hero_with(job, "unbound")
		var costs := []
		for n in 4:
			costs.append(man.special_cost() > 0.0)
			man.mp = man.max_mp
			man.whirlwind_cooldown_timer = 0.0
			await man.perform_whirlwind()
		_check(costs == [true, true, false, true], "  every third special move is free")
		man.free()
		for zone: Node in get_tree().root.find_children("*", "SpellZone", true, false) + get_tree().get_nodes_in_group("helpers"): zone.free()
		BulletManager.bullets.clear()

	var man := await _hero_with("Warrior", "storm")
	var foe := _dummy(man.global_position + Vector2(40, 0))
	var near := _dummy(man.global_position + Vector2(60, 0))
	man.strike(foe, 0.1)
	for i in 2: await get_tree().process_frame
	var once: float = near.hp
	man.strike(foe, 0.1)
	for i in 2: await get_tree().process_frame
	_check(once < near.max_hp and near.hp == once, "lightning strikes those beside the foe, too, and then rests")
	man.free()

	man = await _hero_with("Warrior", "merciless")
	foe.hp = foe.max_hp * 0.11
	near.add_to_group("bosses")
	near.hp = near.max_hp * 0.11
	man.strike(foe, 0.01)
	man.strike(near, 0.01)
	_check(foe.is_dead and not near.is_dead, "a foe below 12% falls to any touch, a boss does not")
	near.free()
	man.free()

	man = await _hero_with("Warrior", "vengeful")
	foe = _dummy(man.global_position + Vector2(40, 0))
	man.take_damage(5.0, man.global_position + Vector2(10, 0), false)
	_check(foe._hold_time > 1.0, "foes freeze when he is hurt")
	foe._hold_time = 0.0
	man.iframe_timer = 0.0
	man.take_damage(5.0, man.global_position + Vector2(10, 0), false)
	_check(foe._hold_time <= 0.0, "  but not at once again")
	foe.free()
	man.free()

	man = await _hero_with("Warrior", "orbit")
	foe = _dummy(man.global_position + Vector2(28, 0))
	for shot in 24:
		BulletManager.spawn_bullet(man.global_position + Vector2.from_angle(shot * TAU / 24.0) * 30.0, Vector2.from_angle(shot), 1.0, false, 5.0, 1.0)
	man.debug_invulnerable = true
	for i in 130: await get_tree().physics_frame
	_check(foe.hp < foe.max_hp and BulletManager.bullets.size() < 8, "the shards cut foes and break shots (%d of 24 left)" % BulletManager.bullets.size())
	BulletManager.bullets.clear()
	foe.free()
	man.free()

	# Coins and potions
	for power: String in ["bloodgilt", "magnetic"]:
		man = await _hero_with("Warrior", power)
		man.hp = 50.0
		var gold := man.gold
		var coin: Node2D = load("res://src/Items/GoldCoin.tscn").instantiate()
		add_child(coin)
		coin.global_position = man.global_position + Vector2(90, 0)
		var potion: DroppedItem = load("res://src/Items/consumables/HealthPotion_Small.tscn").instantiate()
		add_child(potion)
		potion.global_position = man.global_position + Vector2(0, 90)
		var had := man.inventory.count_consumables_by_kind(true)
		for i in 60: await get_tree().physics_frame
		var got: bool = man.gold > gold and man.inventory.count_consumables_by_kind(true) == had + 1
		_check(got == (power == "magnetic"), "coins and potions 90 px away %s" % ("fly to him" if power == "magnetic" else "stay there without the power"))
		if power == "bloodgilt":
			var before := man.hp
			man.collect_gold(1)
			_check(is_equal_approx(man.hp, before + man.max_hp * 0.02), "  but a coin heals him")
			_check(man.pickup_reach == PlayerBase.PICKUP_REACH, "  and his reach is the usual one")
		else:
			_check(man.pickup_reach == PlayerBase.PICKUP_REACH * 2.0, "  and he reaches twice as far")
		for thing: Variant in [coin, potion]:
			if is_instance_valid(thing): thing.free()
		man.free()

	# Once per run, also when the run is left and taken up again
	man = await _hero_with("Sorceress", "phoenix")
	man.take_damage(1000000.0)
	_check(not man.is_dead and is_equal_approx(man.hp, man.max_hp * 0.5) and man.iframe_timer > 2.0, "he rises from death with half his health")
	_check("Spent" in Power.describe(man.inventory.equipment[4], man.powers.risen), "  and the gem says that it is spent")
	StatBus.session_fail.disconnect(WorldManager._on_session_fail)
	man.iframe_timer = 0.0
	man.take_damage(1000000.0)
	_check(man.is_dead, "  but only once")
	for i in 3: await get_tree().process_frame
	StatBus.session_fail.connect(WorldManager._on_session_fail)
	StatBus.selected_character = Job.FIRST

	# The windows have room for what they say
	var books := EquipmentModal.new()
	add_child(books)
	await get_tree().process_frame
	var lines := 0
	for id: String in Power.BOOK:
		books._insp_desc.text = Power.BOOK[id]["text"] + (" Spent for this run." if id == "phoenix" else "")
		lines = maxi(lines, books._insp_desc.get_line_count())
	_check(lines <= 3, "every power can be read in full (%d lines)" % lines)
	books.free()

## Who may wear what, what each stat does for him, and that what drops follows both.
func _test_attributes() -> void:
	var plan := {"Warrior": [2, "strength"], "Barbarian": [2, "strength"], "Druid": [1, "dexterity"], "Assassin": [1, "dexterity"], "Necromancer": [0, "intellect"], "Sorceress": [0, "intellect"]}
	for job: String in Job.ALL:
		var man := await _hero_of(job)
		var bags := man.inventory
		_check(Job.armor() == plan[job][0] and Attributes.main_of() == plan[job][1], "%s: %s armor at most, lives by %s" % [job, str(ArmorWeight.NAMES[plan[job][0]]).to_lower(), plan[job][1]])
		# One ring for each damage stat, equal otherwise
		for slot in bags.equipment.size():
			if slot != 0:
				bags.equipment[slot] = null
		var gain := {}
		var bare: float = man.compute_stats(bags.equipment)["hit_damage"]
		var power := {}
		for stat: String in Attributes.MAIN:
			var ring := ItemGenerator.generate_item(10, 0, 0, ItemData.ItemType.RING)
			ring.stats = Attributes.empty()
			ring.stats[stat] = 40
			ring.crit_bonus = 0.0
			power[stat] = EquipmentModal.compute_item_power(ring)
			gain[stat] = float(man.compute_stats(bags.equipment_with(ring))["hit_damage"]) - bare
			if bags.equip_problem(ring) != "":
				_check(false, "  he may wear %s" % stat)
		var own: String = Attributes.main_of()
		_check(Attributes.MAIN.all(func(stat: String) -> bool: return stat == own or (gain[stat] > 0.0 and is_equal_approx(gain[own], gain[stat] * 4.0) and power[own] > power[stat])), "  %s helps him four times as much as the other two, and the windows say so" % own)
		# Wearing down is allowed, wearing up is not, by any way into the slot
		var worn := []
		for weight in 3:
			bags.equipment[1] = null
			bags.bag[0] = {"item": ItemGenerator.generate_item(5, 0, 2, ItemData.ItemType.ARMOR, ItemGenerator.strongest(ItemData.ItemType.ARMOR, weight)), "count": 1}
			bags.equip_item_to_slot(0, 1, job)
			worn.append(bags.equipment[1] != null)
		_check(range(3).all(func(weight: int) -> bool: return worn[weight] == (weight <= plan[job][0])), "  wears his own weight and below, and nothing above")
		# An old save with a full bag cannot put the plate away; then it does nothing for him
		var plate := ItemGenerator.generate_item(5, 0, 3, ItemData.ItemType.ARMOR, "Sovereign Plate Cuirass")
		bags.equipment[1] = plate
		_check((bags.get_equipment_stats()["def"] >= plate.stats["def"]) == (plan[job][0] == 2), "  plate protects only those who can carry it")
		# What drops for him
		var armor := [0, 0, 0]
		var useful := 0
		var stats := {"strength": 0, "dexterity": 0, "intellect": 0}
		for i in 3000:
			var item := ItemGenerator.generate_item(8, 0, 2)
			useful += int(Job.can_use(job, item))
			if ArmorWeight.of(item) >= 0:
				armor[ArmorWeight.of(item)] += 1
			for stat: String in stats:
				stats[stat] += int(item.stats[stat] > 0)
		var all_armor: float = armor[0] + armor[1] + armor[2]
		var all_stats: float = stats["strength"] + stats["dexterity"] + stats["intellect"]
		_check(armor[plan[job][0]] > all_armor * 0.6 and armor.min() > 0 and useful > 2400, "  of his drops %d%% are of use, and %d%% of the armor is %s" % [useful / 30.0, armor[plan[job][0]] / all_armor * 100.0, str(ArmorWeight.NAMES[plan[job][0]]).to_lower()])
		_check(stats[own] > all_stats * 0.6 and stats.values().min() > 0, "  %d%% of their damage stats are %s, the rest is for the others" % [stats[own] / all_stats * 100.0, own])
		man.free()
	StatBus.selected_character = Job.FIRST
	# The windows have room for the names of the stats
	var books := EquipmentModal.new()
	add_child(books)
	await get_tree().process_frame
	var cell: Label = books._compare_rows[0][0]
	var tight := EquipmentModal.STAT_ORDER.filter(func(stat: Dictionary) -> bool: return cell.get_theme_font("font").get_string_size(EquipmentModal.label_of(stat), 0, -1, cell.get_theme_font_size("font_size")).x > maxf(cell.size.x, cell.custom_minimum_size.x))
	_check(tight.is_empty(), "every stat's name fits its column of %d px %s" % [maxf(cell.size.x, cell.custom_minimum_size.x), tight.map(func(s: Dictionary) -> String: return EquipmentModal.label_of(s))])
	books.free()
	var board := JobPanel.new()
	add_child(board)
	for i in 3: await get_tree().process_frame
	_check(board.size.y <= 972.0 and board.size.x <= 1728.0, "the job window still fits the screen (%d x %d)" % [board.size.x, board.size.y])
	board.free()
	# Each kind of gear mostly carries what those who wear it live by, but now and then a smith did it his way
	for weight in 3:
		var right := 0
		var odd := 0
		for i in 1500:
			var item := ItemGenerator.generate_item(8, 0, 2, ItemData.ItemType.ARMOR)
			if ArmorWeight.of(item) == weight:
				if item.stats[Attributes.MAIN[weight]] > 0:
					right += 1
				else:
					odd += 1
		_check(right > odd * 8 and odd > 0, "%s armor carries %s (%d), rarely another trade's (%d)" % [str(ArmorWeight.NAMES[weight]).to_lower(), Attributes.MAIN[weight], right, odd])
	# Gear from older saves
	for old: Array in [["Yew Longbow", ItemData.ItemType.WEAPON, "dexterity"], ["Iron Broadsword", ItemData.ItemType.WEAPON, "strength"], ["Bonewood Staff", ItemData.ItemType.WEAPON, "intellect"], ["Emerald Bloodband", ItemData.ItemType.RING, "strength"]]:
		var data := InventoryComponent.pack_item(ItemGenerator.generate_item(5, 0, 1, old[1], old[0]))
		data["stats"] = {"max_hp": 0.0, "max_mp": 0.0, "att": 7, "def": 1, "spd": 0, "dex": 5, "vit": 0, "wis": 3}
		var now: Dictionary = InventoryComponent.unpack_item(data).stats
		_check(now[old[2]] == 7 and now["agility"] == 5 and now["spirit"] == 3 and now["def"] == 1 and not now.has("att"), "an old %s keeps its points: 7 attack are %s now" % [old[0], old[2]])

## Only those who fight hand to hand can guard.
func _test_who_guards() -> void:
	for job: String in Job.ALL:
		var man := await _hero_of(job)
		man.mp = man.max_mp
		Input.action_press("shoot_secondary")
		for i in 3: await get_tree().physics_frame
		var fights_close: bool = job in ["Warrior", "Barbarian"]
		_check(man.is_blocking == fights_close and ActionBar.info("block").is_empty() != fights_close, "%s %s" % [job, "can guard" if fights_close else "has no guard"])
		Input.action_release("shoot_secondary")
		for i in 2: await get_tree().physics_frame
		man.free()
	StatBus.selected_character = Job.FIRST

## Fingers charge a shot the same way as the mouse button.
func _test_touch_charge() -> void:
	var man := await _hero_of("Druid", {"heartseeker": 1})
	TouchControls.on = true
	TouchControls.held["attack"] = true
	for i in 85: await get_tree().physics_frame
	var drawn := man._charge
	BulletManager.bullets.clear()
	TouchControls.held.erase("attack")
	for i in 6: await get_tree().physics_frame
	_check(drawn >= PlayerBase.CHARGE_TIME and BulletManager.bullets.size() == 1 and BulletManager.bullets[0].pierce == 99, "a finger held on the attack button draws the bow, lifting it shoots")
	TouchControls.on = false
	man.free()
	StatBus.selected_character = Job.FIRST

## The start screen's test heroes: all at full level, and the real save stays as it is.
func _test_test_heroes() -> void:
	SaveManager.save_slot("Warrior", {"level": 3, "gold": 7})
	Camp.set_job("Warrior")
	var real := FileAccess.get_file_as_string(SaveManager.SAVE_PATH)
	TestHeroes.start()
	for job: String in Job.ALL:
		var man := await _hero_of(job, {}, false)
		SaveManager.apply_save(job, man)
		for i in 2: await get_tree().process_frame
		var worn := man.inventory.equipment.filter(func(item: ItemData) -> bool: return item != null).size()
		_check(man.level == 30 and man.talents.get_unspent_points() == 24 and worn == (8 if Job.of(job)["shield"] else 7) \
			and man.inventory.equipment.all(func(item: ItemData) -> bool: return item == null or (item.item_level == 30 and Job.can_use(job, item))), "%s: level %d, %d points, %d worn, %d in the bag, %d health" % [job, man.level, man.talents.get_unspent_points(), worn, man.inventory.get_used_bag_count(), man.max_hp])
		# Costs stay as they are, so what pays for them may not run away, whatever the gear rolls
		var most := {"max_mp": 0.0, "stamina": 0.0, "move_speed": 0.0}
		for i in 60:
			man.inventory.deserialize_inventory(TestHeroes._hero(job)["inventory"])
			man.recalculate_stats()
			most = {"max_mp": maxf(most["max_mp"], man.max_mp), "stamina": maxf(most["stamina"], man.stamina_per_second()), "move_speed": maxf(most["move_speed"], man.move_speed)}
		_check(most["max_mp"] <= 2.5 * float(Job.of(job)["mp"]) and most["stamina"] <= 2.5 * (2.0 + 0.275 * float(Job.of(job)["spirit"])) and most["move_speed"] < 200.0, "  the best of 60 sets of gear: bar %.0f, %.1f stamina a second, speed %.0f" % [most["max_mp"], most["stamina"], most["move_speed"]])
		if job == "Barbarian":
			for id: String in man.talents.defs(): # Two weapons can be worn from what lies in his bag
				if int(man.talents.defs()[id]["tier"]) == TalentComponent.KEYSTONE_TIER and int(man.talents.defs()[id]["tab"]) == 0:
					man.talents.ranks[id] = 1
			var ones := range(InventoryComponent.BAG_SIZE).filter(func(i: int) -> bool: return man.inventory.bag[i]["item"] != null and InventoryComponent._is_one_handed(man.inventory.bag[i]["item"]))
			man.inventory.equip_item_to_slot(ones[0], 0, job)
			_check(ones.size() >= 2 and man.inventory.equip_item_to_slot(ones[1], 6, job) and man.inventory.is_dual(), "he has two one-handed weapons for Wrath and Fury")
		man.free()
	for on: bool in [true, false]: # Trying builds: points can be taken back, but only here
		if not on:
			TestHeroes.stop()
		var man := await _hero_of("Barbarian", {"brutal_might": 5}, false)
		man.talents.sync_level(30)
		var window := TalentTreeModal.new()
		add_child(window)
		window.bind_player(man)
		var button := window.find_child("Reset", true, false) as Button
		if on:
			button.pressed.emit()
			_check(man.talents.get_total_spent() == 0, "a test hero can take his talent points back")
		else:
			_check(button == null, "a real hero cannot")
		window.free()
		man.free()
	TestHeroes.start()
	SaveManager.clear_character("Druid")
	TestHeroes.stock()
	_check(int(SaveManager.load_character("Druid").get("level", 0)) == 30 and Camp.embers() == TestHeroes.EMBERS, "a fallen test hero gets up again")
	_check(WorldManager.run_path != WorldManager.RUN_PATH, "the test run has its own file")
	TestHeroes.stop()
	_check(FileAccess.get_file_as_string(SaveManager.SAVE_PATH) == real and int(SaveManager.load_character("Warrior")["level"]) == 3 and Camp.embers() != TestHeroes.EMBERS, "the real save is untouched")
	SaveManager.clear_character("Warrior")
	StatBus.selected_character = Job.FIRST

## Whatever a crate can hold really falls out (a wrong load order once left the scene empty).
func _test_crate_drops() -> void:
	var man := await _hero_of("Warrior")
	var yard := Node2D.new()
	add_child(yard)
	var crate: BreakableObject = load("res://src/World/BreakableObject.tscn").instantiate()
	yard.add_child(crate)
	var fell := [0, 0] # Coins (he gathers them at once) and potions
	yard.child_entered_tree.connect(func(n: Node) -> void: fell[1 if n is DroppedItem and n.item_resource != null else 0] += 1)
	for i in 600:
		crate._drop_contents()
	for i in 8: await get_tree().physics_frame
	_check(fell[0] > 80 and fell[1] > 0, "600 crates: %d coins and %d potions fell out" % fell)
	yard.free()
	man.free()

func _test_small_foes() -> void:
	for place: String in ["Dungeon", "Fields", "Town"]:
		var biome: Biome = load("res://src/World/Biomes/%sBiome.tres" % place)
		var kinds := {}
		for scene in biome.basic_enemy_scenes:
			kinds[scene.resource_path.get_file()] = true
		_check(kinds.size() == 3, "%s: %s" % [place, ", ".join(kinds.keys())])

	# A rolly polly rolls over him once, and lands on its back at the wall behind him
	var man := await _hero_of("Warrior")
	var wall := StaticBody2D.new()
	var box := CollisionShape2D.new()
	box.shape = RectangleShape2D.new()
	box.shape.size = Vector2(20, 300)
	wall.add_child(box)
	wall.position = man.global_position + Vector2(-90, 0)
	add_child(wall)
	var bug: RollyPolly = Instantiate.Rolly(1)
	bug.position = man.global_position + Vector2(100, 0)
	add_child(bug)
	bug.fire_timer = 0.0
	man.set_physics_process(false)
	man.hp = man.max_hp
	var seen := {}
	var shell := 1.0
	var hits := 0
	var health := man.hp
	for i in 200:
		await get_tree().physics_frame
		seen[bug._state] = true
		shell = minf(shell, bug.takes)
		if man.hp < health: hits += 1
		health = man.hp
		if bug._state == RollyPolly.DAZED: break
	_check(seen.has(RollyPolly.CURL) and seen.has(RollyPolly.ROLL) and hits == 1, "a rolly polly curls up and rolls over him, once (%d)" % hits)
	_check(bug._state == RollyPolly.DAZED and shell == 0.5 and bug.takes == 1.5, "  the wall behind him puts it on its back")
	var dazed: float = man._situation(bug)
	bug._enter(RollyPolly.CURL)
	var curled: float = man._situation(bug)
	_check(is_equal_approx(dazed, curled * 3.0), "  there it takes three times what it takes curled up")
	bug.hold(1.0, "ice")
	for i in 3: await get_tree().physics_frame
	_check(bug._state == RollyPolly.WALK and bug.takes == 1.0, "  freezing it puts an end to that")
	bug.free()
	wall.free()

	# A bat swoops down and bites, and is off again
	var bat: Bat = Instantiate.Flyer(1)
	bat.position = man.global_position + Vector2(60, 0)
	add_child(bat)
	bat.fire_timer = 0.0
	man.iframe_timer = 0.0
	man.hp = man.max_hp
	health = man.hp
	hits = 0
	seen.clear()
	for i in 90:
		await get_tree().physics_frame
		seen[bat._state] = true
		if man.hp < health: hits += 1
		health = man.hp
	_check(seen.size() == 3 and hits == 1 and bat._state == Bat.FLUTTER, "a bat rises, swoops and bites once (%d)" % hits)
	var near := 1000.0
	var far := 0.0
	bat.fire_timer = 100.0
	for i in 60: await get_tree().physics_frame
	for i in 120:
		await get_tree().physics_frame
		var off := bat.global_position.distance_to(man.global_position)
		near = minf(near, off)
		far = maxf(far, off)
	_check(near > 25.0 and far < 110.0, "  and otherwise flutters around him (%.0f to %.0f away)" % [near, far])
	bat.free()
	man.free()
	StatBus.selected_character = Job.FIRST

func _test_telegraphs() -> void:
	# The shapes: what is in them and what is not
	for row: Array in [
		["circle", Telegraph.circle(40.0), [Vector2(0, 38), Vector2(-20, 5)], [Vector2(0, 46), Vector2(50, 0)]],
		["ring", Telegraph.ring(40.0, 80.0), [Vector2(60, 0), Vector2(0, -75)], [Vector2(10, 0), Vector2(0, 90)]],
		["cone", Telegraph.cone(Vector2.UP, 60.0, 90.0), [Vector2(0, -50), Vector2(20, -30)], [Vector2(0, 20), Vector2(40, -10), Vector2(0, -70)]],
		["lane", Telegraph.lane(Vector2(0, 5), 100.0, 20.0), [Vector2(0, 90), Vector2(8, 40)], [Vector2(20, 40), Vector2(0, -12), Vector2(0, 110)]]]:
		var zone: Telegraph = row[1]
		add_child(zone)
		var right: bool = row[2].all(func(at: Vector2) -> bool: return zone.hits(at)) and not row[3].any(func(at: Vector2) -> bool: return zone.hits(at))
		_check(right, "a %s hits who stands in it, and nobody else" % row[0])
		zone.free()

	var man := await _hero_of("Warrior")
	man.set_physics_process(false)
	var boss: EnemyBase = Instantiate.EliteCrab(1)
	boss.position = man.global_position + Vector2(-40, 0)
	add_child(boss)
	boss.fire_timer = 1000.0
	var strike := func(away: Vector2) -> float: # Health lost to one slam
		var home := man.global_position
		man.hp = man.max_hp
		man.iframe_timer = 0.0
		var zone := Telegraph.circle(58.0)
		zone.damage = 40.0
		boss.cast(zone)
		for i in 25: await get_tree().physics_frame
		_check(man.hp == man.max_hp and boss.is_casting(), "  nothing happens before it is full")
		man.global_position += away
		for i in 40: await get_tree().physics_frame
		man.global_position = home
		return man.max_hp - man.hp
	_check(await strike.call(Vector2.ZERO) > 5.0, "who stays in a slam is hurt")
	_check(await strike.call(Vector2(40, 0)) == 0.0, "who walks out of it is not")
	var wall := StaticBody2D.new()
	var box := CollisionShape2D.new()
	box.shape = RectangleShape2D.new()
	box.shape.size = Vector2(6, 200)
	wall.add_child(box)
	wall.position = man.global_position + Vector2(-20, 0)
	add_child(wall)
	for i in 2: await get_tree().physics_frame
	_check(await strike.call(Vector2.ZERO) == 0.0, "a wall keeps it off")
	wall.free()

	# A freeze or a heavy knock stops it, a light one does not
	boss.cast(Telegraph.circle(58.0))
	boss.knockback(Vector2.RIGHT, 50.0, 0.1)
	_check(boss.is_casting(), "a light blow does not put him off")
	boss.hold(0.5, "ice")
	for i in 3: await get_tree().physics_frame
	_check(not boss.is_casting(), "a freeze does")
	_check(boss._open_time > 1.5 and is_equal_approx(boss.frailty(), 1.5), "  and leaves him open: he takes half as much again")
	boss.cast(Telegraph.circle(58.0))
	boss._open_time = 0.0
	boss._hold_time = 0.0
	boss.knockback(Vector2.RIGHT, 50.0, 0.32)
	_check(not boss.is_casting() and boss._open_time > 0.0, "a warhammer stops an elite as well")
	var stood := boss.global_position
	boss.fire_timer = 0.0
	for i in 100: await get_tree().physics_frame
	_check(boss._open_time > 0.0 and not boss._telegraph_pending and boss.global_position.distance_to(stood) < 25.0, "  he does nothing while it lasts")
	for i in 40: await get_tree().physics_frame
	_check(boss._open_time <= 0.0 and boss.frailty() == 1.0, "  and two seconds later he is himself again")
	boss.free()
	var crab: EnemyBase = Instantiate.Crab(1)
	crab.position = man.global_position + Vector2(-24, 0)
	add_child(crab)
	crab.attack_timer = 0.0
	crab._fire_pattern()
	_check(crab.is_casting() and crab._cast.shape == Telegraph.CONE, "a crab shows its swipe")
	crab.knockback(Vector2.LEFT, 200.0, 0.32)
	_check(not crab.is_casting(), "  and a warhammer stops it")
	crab._stagger_timer = 0.0
	crab.cast(Telegraph.circle(58.0))
	var left_over := crab._cast
	crab.free()
	for i in 20: await get_tree().physics_frame
	_check(not is_instance_valid(left_over), "  the ground clears when he is gone")

	for what: Array in [["a rolly polly", Instantiate.Rolly(1), RollyPolly.CURL], ["a bat", Instantiate.Flyer(1), Bat.RISE]]:
		for way in ["frozen", "knocked"]:
			var foe: EnemyBase = what[1].duplicate() if way == "frozen" else what[1]
			foe.position = man.global_position + Vector2(60, 0)
			add_child(foe)
			foe._enter(what[2])
			if way == "frozen": foe.hold(0.3, "ice")
			else: foe.knockback(Vector2.RIGHT, 100.0, 0.32)
			for i in 4: await get_tree().physics_frame
			_check(foe._state == 0 and foe._open_time > 0.0 and is_equal_approx(foe.frailty(), 1.5), "%s can be %s out of it, and is open" % [what[0], way])
			foe.free()

	# The minotaur: every kind of blow, whole and wounded
	man.debug_invulnerable = true
	var bull: EnemyBase = Instantiate.Minotaur(1)
	bull.position = man.global_position + Vector2(-60, 0)
	add_child(bull)
	var shapes := {}
	for i in 24:
		bull.hp = bull.max_hp * (1.0 if i < 6 else 0.3)
		bull.global_position = man.global_position + Vector2(-60 if i % 2 == 0 else -140, 0)
		bull._heavy_blow(bull.global_position.distance_to(man.global_position))
		shapes["%d%s" % [bull._cast.shape, " wounded" if i >= 6 else ""]] = true
	bull.knockback(Vector2.LEFT, 200.0, 0.32)
	bull.hold(1.0, "ice")
	for i in 2: await get_tree().physics_frame
	_check(bull.is_casting() and bull._open_time <= 0.0, "nothing interrupts the minotaur")
	_check(shapes.size() == 5, "the minotaur swings and charges, and wounded he stamps and brings the roof down (%d kinds)" % shapes.size())
	bull._drop_cast()
	bull.global_position = man.global_position + Vector2(-140, 0)
	bull.hp = bull.max_hp
	bull._heavy_blow(140.0)
	for i in 80: await get_tree().physics_frame
	_check(bull.global_position.x > man.global_position.x and bull.collision_mask == 7, "  his charge carries him past")
	bull.free()
	for zone in get_tree().get_nodes_in_group("telegraphs"): zone.free()
	BulletManager.bullets.clear()
	man.free()
	StatBus.selected_character = Job.FIRST

func _test_dual_wield() -> void:
	var man := await _hero_of("Barbarian")
	var inv := man.inventory
	inv.clear_bag()
	inv.equipment[0] = _one_hander()
	inv.bag[0] = {"item": _one_hander(), "count": 1}
	var second: ItemData = inv.bag[0]["item"]
	_check(WeaponClass.of(inv.equipment[0])["two_handed"] == false and Job.can_use("Barbarian", second), "a Barbarian can use one-handed weapons (%s, %s)" % [inv.equipment[0].name, second.name])
	_check(not inv.fits(second, 6), "but only one, without Wrath and Fury")
	var alone := man.compute_stats(inv.equipment)
	man.talents.ranks = {"wrath_and_fury": 1}
	_check(inv.equip_item(0, "Barbarian") and inv.equipment[6] == second and inv.is_dual(), "with it the second goes into the other hand")
	var both := man.compute_stats(inv.equipment)
	_check(both["damage_per_second"] > alone["damage_per_second"] * 1.45 and both["block_mitigation"] == 0.0, "two weapons do %.2fx the damage, and only parry" % (both["damage_per_second"] / alone["damage_per_second"]))
	_check(man.avatar.second_sprite.visible and man.avatar.shield_pivot.visible and not man.avatar.shield_sprite.visible, "both are seen in his hands")
	var foe := _dummy(man.global_position + (man.get_global_mouse_position() - man.global_position).normalized() * 20.0)
	Input.action_press("shoot")
	for i in 100: await get_tree().physics_frame
	Input.action_release("shoot")
	_check(foe.hp < 100000.0 and man.mp > 12.0, "he strikes with them and builds rage (%d)" % int(man.mp))
	for i in 40: await get_tree().physics_frame
	var saved := inv.serialize_inventory()
	inv.deserialize_inventory(saved)
	_check(inv.equipment[6] != null and inv.equipment[6].name == second.name, "both survive saving")
	inv.bag[3] = {"item": _weapon("Siege Warhammer"), "count": 1}
	inv.equip_item(3, "Barbarian")
	_check(inv.is_two_handing() and inv.equipment[6] == null, "a hammer sends the second one to the bag")
	inv.clear_bag()
	inv.equipment[0] = _one_hander()
	inv.equipment[6] = _one_hander()
	inv.inventory_changed.emit()
	man.talents.reset_talents()
	_check(inv.equipment[6] == null and inv.get_used_bag_count() == 1, "when he forgets the talent, the second weapon goes to the bag")
	foe.free()
	man.free()
	StatBus.selected_character = Job.FIRST

func _one_hander() -> ItemData:
	for i in 500:
		var item := ItemGenerator.generate_item(5, 0, ItemData.Rarity.COMMON, ItemData.ItemType.WEAPON)
		if WeaponClass.kind_of(item) == "axe":
			return item
	return null
