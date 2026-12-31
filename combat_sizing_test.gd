extends Node

var _passed: int = 0
var _failed: int = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS: ", msg)
	else:
		_failed += 1
		print("FAIL: ", msg)

func _ready() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var warrior_scene: PackedScene = load("res://src/Player/Warrior.tscn")
	var player: PlayerBase = warrior_scene.instantiate() as PlayerBase
	add_child(player)
	await get_tree().physics_frame

	var avatar: WarriorAvatar = player.avatar
	var mk_item = func(t: int, nm: String, icon_p: String) -> ItemData:
		var it := ItemData.new()
		it.name = nm
		it.type = t as ItemData.ItemType
		it.icon_path = icon_p
		it.icon = load(icon_p) if ResourceLoader.exists(icon_p) else null
		return it

	# 1. Zero shield/weapon deformation while blocking
	player.inventory.equipment[0] = mk_item.call(ItemData.ItemType.WEAPON, "Iron Broadsword", "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 1.png")
	player.inventory.equipment[6] = mk_item.call(ItemData.ItemType.OFFHAND, "Ironbound Kite Shield", "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 3.png")
	avatar.apply_equipment(player.inventory)

	Input.action_press("shoot_secondary")
	player._start_blocking()
	await get_tree().process_frame
	await get_tree().process_frame
	var eff_sx: float = avatar.rig_root.scale.x * avatar.shield_pivot.scale.x
	var eff_sy: float = avatar.rig_root.scale.y * avatar.shield_pivot.scale.y
	_check(absf(eff_sx - eff_sy) < 0.001, "Shield effective scale stays square while blocking (sx=%.4f, sy=%.4f)" % [eff_sx, eff_sy])
	var wp_sx: float = avatar.rig_root.scale.x * avatar.weapon_pivot.scale.x
	var wp_sy: float = avatar.rig_root.scale.y * avatar.weapon_pivot.scale.y
	_check(absf(wp_sx - wp_sy) < 0.001, "Weapon effective scale stays square while blocking (sx=%.4f, sy=%.4f)" % [wp_sx, wp_sy])
	Input.action_release("shoot_secondary")
	player._stop_blocking()
	await get_tree().physics_frame

	# 2. Zero skating/sliding while attacking
	Input.action_press("move_right")
	player.is_swinging = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(player.velocity == Vector2.ZERO, "velocity is ZERO while swinging melee with move_right held (got %s)" % str(player.velocity))
	player.is_swinging = false
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(player.velocity.length() > 1.0, "Moves again after swing finishes (speed=%.1f)" % player.velocity.length())
	Input.action_release("move_right")

	# 3. Archetype sizing for Shields & Weapons
	var s_buckler: float = WarriorAvatar._resolve_shield_scale(mk_item.call(ItemData.ItemType.OFFHAND, "Oak Buckler", "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 1.png"))
	var s_targe: float = WarriorAvatar._resolve_shield_scale(mk_item.call(ItemData.ItemType.OFFHAND, "Iron Targe", "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 2.png"))
	var s_kite: float = WarriorAvatar._resolve_shield_scale(mk_item.call(ItemData.ItemType.OFFHAND, "Ironbound Kite Shield", "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 3.png"))
	var s_tower: float = WarriorAvatar._resolve_shield_scale(mk_item.call(ItemData.ItemType.OFFHAND, "Bulwark Tower Shield", "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 5.png"))
	_check(s_buckler < s_kite and s_targe < s_kite and s_kite < s_tower, "Shield sizing: buckler/targe (%.2f/%.2f) < kite (%.2f) < tower (%.2f)" % [s_buckler, s_targe, s_kite, s_tower])

	var w_dagger: float = WarriorAvatar._resolve_weapon_scale(mk_item.call(ItemData.ItemType.WEAPON, "Steel Dagger", "res://src/Assets/INVENTORY ICONS/DAGGERS/DAGGER 7.png"))
	var w_broad: float = WarriorAvatar._resolve_weapon_scale(mk_item.call(ItemData.ItemType.WEAPON, "Iron Broadsword", "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 1.png"))
	var w_long: float = WarriorAvatar._resolve_weapon_scale(mk_item.call(ItemData.ItemType.WEAPON, "Knight's Longsword", "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 4.png"))
	var w_great: float = WarriorAvatar._resolve_weapon_scale(mk_item.call(ItemData.ItemType.WEAPON, "Crimson Greatsword", "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 8.png"))
	var w_hammer: float = WarriorAvatar._resolve_weapon_scale(mk_item.call(ItemData.ItemType.WEAPON, "Siege Warhammer", "res://src/Assets/INVENTORY ICONS/HAMMERS/HAMMER 5.png"))
	_check(w_dagger < w_broad and w_broad < w_long and w_long < w_great and w_long < w_hammer, "Weapon sizing: dagger(%.2f) < broad(%.2f) < long(%.2f) < great(%.2f)/hammer(%.2f)" % [w_dagger, w_broad, w_long, w_great, w_hammer])

	# 4. visual_scale round-trip serialization
	var custom_it: ItemData = mk_item.call(ItemData.ItemType.WEAPON, "Custom Blade", "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 1.png")
	custom_it.visual_scale = 1.42
	player.inventory.equipment[0] = custom_it
	var inv2 := InventoryComponent.new()
	inv2.deserialize_inventory(player.inventory.serialize_inventory())
	_check(absf(inv2.equipment[0].visual_scale - 1.42) < 0.001, "visual_scale persists across serialize/deserialize")

	print("=== RESULTS: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)
