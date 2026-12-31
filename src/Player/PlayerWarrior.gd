extends PlayerBase
class_name PlayerWarrior
## Playable SOUL-style Warrior:
## [LMB] 3-Hit Sword Cleave Combo (0 Stamina)
## [RMB] Shield Block & Timed Sword Parry (first 0.30s reflects & shocks)
## [Q]   Whirlwind Spin (360° AoE cyclone)
## [Space] Heroic Leap (invulnerable lunge + Thunderous Leap landing slam)

func _ready():
	melee_primary = true
	can_shoot = false
	can_melee = true

	# Warrior frontline baseline attributes
	base_max_hp = 190.0
	hp = 190.0
	base_max_mp = 100.0
	mp = 100.0
	base_att = 12
	base_def = 3
	base_spd = 10
	base_dex = 10
	base_vit = 12
	base_wis = 10
	initial_base_melee_damage = 52.0

	perks = [
		{"text": "CLEAVE COMBO", "is_class_perk": true},
		{"text": "SWORD PARRY", "is_class_perk": true},
		{"text": "WHIRLWIND [Q]", "is_class_perk": true}
	]

	_configure_warrior_sprites()
	super._ready()
	_grant_starter_kit_if_fresh()
	print("Warrior initialized!")

func _configure_warrior_sprites() -> void:
	if not sprite: return
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")

	_add_anim(frames, "idle", [
		"res://src/Assets/Characters/WARRIOR/IDLE 1.png",
		"res://src/Assets/Characters/WARRIOR/IDLE 2.png",
		"res://src/Assets/Characters/WARRIOR/IDLE 3.png",
		"res://src/Assets/Characters/WARRIOR/IDLE 4.png"
	], 6.0, true)

	_add_anim(frames, "walk", [
		"res://src/Assets/Characters/WARRIOR/WALK 1.png",
		"res://src/Assets/Characters/WARRIOR/WALK 2.png",
		"res://src/Assets/Characters/WARRIOR/WALK 3.png",
		"res://src/Assets/Characters/WARRIOR/WALK 4.png"
	], 10.0, true)

	_add_anim(frames, "attack_1", [
		"res://src/Assets/Characters/WARRIOR/ATTACK 1.png",
		"res://src/Assets/Characters/WARRIOR/ATTACK 2.png"
	], 14.0, false)

	_add_anim(frames, "attack_2", [
		"res://src/Assets/Characters/WARRIOR/ATTACK 2.png",
		"res://src/Assets/Characters/WARRIOR/ATTACK 3.png"
	], 14.0, false)

	_add_anim(frames, "attack_3", [
		"res://src/Assets/Characters/WARRIOR/S ATTACK 2.png",
		"res://src/Assets/Characters/WARRIOR/S ATTACK 3.png",
		"res://src/Assets/Characters/WARRIOR/ATTACK 3.png"
	], 16.0, false)

	_add_anim(frames, "whirlwind", [
		"res://src/Assets/Characters/WARRIOR/S ATTACK 1.png",
		"res://src/Assets/Characters/WARRIOR/S ATTACK 2.png",
		"res://src/Assets/Characters/WARRIOR/S ATTACK 3.png",
		"res://src/Assets/Characters/WARRIOR/S ATTACK 4.png",
		"res://src/Assets/Characters/WARRIOR/S ATTACK 5.png"
	], 15.0, false)

	_add_anim(frames, "block", [
		"res://src/Assets/Characters/WARRIOR/SHIELD HIT 1.png",
		"res://src/Assets/Characters/WARRIOR/SHIELD HIT 2.png",
		"res://src/Assets/Characters/WARRIOR/SHIELD HIT 3.png"
	], 12.0, false)

	_add_anim(frames, "leap", [
		"res://src/Assets/Characters/WARRIOR/JUMP 1.png",
		"res://src/Assets/Characters/WARRIOR/JUMP 2.png",
		"res://src/Assets/Characters/WARRIOR/JUMP 3.png",
		"res://src/Assets/Characters/WARRIOR/JUMP 4.png"
	], 14.0, false)

	sprite.sprite_frames = frames
	# 320x320 source canvas -> 0.115 world scale gives a crisp ~20px hero silhouette with visible blade arcs!
	sprite.scale = Vector2(0.115, 0.115)
	sprite.position = Vector2(0, -3)
	sprite.play("idle")

func _add_anim(frames: SpriteFrames, anim_name: String, paths: Array, fps: float, loop: bool) -> void:
	frames.add_animation(anim_name)
	frames.set_animation_speed(anim_name, fps)
	frames.set_animation_loop(anim_name, loop)
	for p in paths:
		if ResourceLoader.exists(p):
			frames.add_frame(anim_name, load(p))

func _grant_starter_kit_if_fresh() -> void:
	# Wait until SaveManager.apply_save (called deferred in Main.gd) has run before checking if fresh!
	await get_tree().process_frame
	if not is_inside_tree() or not inventory: return
	var has_any := false
	for eq in inventory.equipment:
		if eq != null:
			has_any = true
			break
	if not has_any and inventory.get_used_bag_count() == 0 and level == 1:
		# Equip starter Worn Broadsword + Oak Buckler + 2 Small Health Potions + 1 Stamina Potion
		var starter_sword = ItemGenerator.generate_item(1, 0, ItemData.Rarity.COMMON, ItemData.ItemType.WEAPON)
		starter_sword.name = "Recruit's Iron Broadsword"
		var starter_shield = ItemGenerator.generate_item(1, 0, ItemData.Rarity.COMMON, ItemData.ItemType.OFFHAND)
		starter_shield.name = "Vanguard Oak Buckler"
		inventory.equipment[0] = starter_sword
		inventory.equipment[6] = starter_shield
		var hp_pot = load("res://src/Items/consumables/HealthPotion_Small.tres")
		var mp_pot = load("res://src/Items/consumables/StaminaPotion_Small.tres")
		if hp_pot is ItemData:
			inventory.add_to_bag(hp_pot, 3)
		if mp_pot is ItemData:
			inventory.add_to_bag(mp_pot, 2)
		inventory.inventory_changed.emit()
