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

	# 3. Each weapon and shield archetype picks its own sprite, and they differ in size
	var shield_h := func(nm: String, n: int) -> int:
		var kind: String = WarriorAvatar._resolve_shield_kind(mk_item.call(ItemData.ItemType.OFFHAND, nm, "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD %d.png" % n))
		return WarriorAvatar._art("shield_" + kind).get_height()
	var buckler_h: int = shield_h.call("Oak Buckler", 1)
	var kite_h: int = shield_h.call("Ironbound Kite Shield", 3)
	var tower_h: int = shield_h.call("Bulwark Tower Shield", 5)
	_check(buckler_h < kite_h and kite_h < tower_h, "Shield sprites: buckler (%d) < kite (%d) < tower (%d) px tall" % [buckler_h, kite_h, tower_h])

	var weapon_w := func(nm: String) -> int:
		var kind: String = WeaponClass.kind_of(mk_item.call(ItemData.ItemType.WEAPON, nm, ""))
		return WarriorAvatar._art("weapon_" + kind).get_width()
	var dagger_w: int = weapon_w.call("Steel Dagger")
	var sword_w: int = weapon_w.call("Knight's Longsword")
	var great_w: int = weapon_w.call("Crimson Greatsword")
	_check(dagger_w < sword_w and sword_w < great_w, "Weapon sprites: dagger (%d) < sword (%d) < greatsword (%d) px long" % [dagger_w, sword_w, great_w])

	# 4. visual_scale round-trip serialization
	var custom_it: ItemData = mk_item.call(ItemData.ItemType.WEAPON, "Custom Blade", "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 1.png")
	custom_it.visual_scale = 1.42
	player.inventory.equipment[0] = custom_it
	var inv2 := InventoryComponent.new()
	inv2.deserialize_inventory(player.inventory.serialize_inventory())
	_check(absf(inv2.equipment[0].visual_scale - 1.42) < 0.001, "visual_scale persists across serialize/deserialize")

	print("=== RESULTS: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)
