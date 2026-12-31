extends PlayerBase
class_name PlayerWarrior
## Playable SOUL-style Warrior with Live Modular Visible Equipment Paperdoll (WarriorAvatar):
## [LMB] 3-Hit Weapon Cleave Combo (0 Stamina)
## [RMB] Shield Block & Timed Parry (first 0.30s reflects & shocks)
## [Q]   Whirlwind Spin (360Â° AoE cyclone)
## [Space] Heroic Leap (invulnerable lunge + Thunderous Leap landing slam)

func _ready() -> void:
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

	_setup_modular_avatar()
	super._ready()

	if inventory:
		if not inventory.inventory_changed.is_connected(_sync_avatar_equipment):
			inventory.inventory_changed.connect(_sync_avatar_equipment)
		_sync_avatar_equipment()

	_grant_starter_kit_if_fresh()
	print("Warrior initialized with modular paperdoll!")

func _setup_modular_avatar() -> void:
	if sprite:
		sprite.visible = false
		sprite.stop()

	if has_node("WarriorAvatar"):
		avatar = get_node("WarriorAvatar") as WarriorAvatar
	if avatar == null:
		avatar = WarriorAvatar.new()
		avatar.name = "WarriorAvatar"
		add_child(avatar)

	avatar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	avatar.position = Vector2(0.0, -1.0)
	avatar.scale = Vector2(1.0, 1.0)

func _sync_avatar_equipment() -> void:
	if is_instance_valid(avatar) and inventory != null:
		avatar.apply_equipment(inventory)

func _grant_starter_kit_if_fresh() -> void:
	# Wait until SaveManager.apply_save (called deferred in Main.gd) has run before checking if fresh!
	await get_tree().process_frame
	if not is_inside_tree() or not inventory:
		return
	var has_any: bool = false
	for eq in inventory.equipment:
		if eq != null:
			has_any = true
			break
	if not has_any and inventory.get_used_bag_count() == 0 and level == 1:
		# Equip starter Worn Broadsword + Oak Buckler + 3 Small Health Potions + 2 Stamina Potions
		var starter_sword: ItemData = ItemGenerator.generate_item(1, 0, ItemData.Rarity.COMMON, ItemData.ItemType.WEAPON)
		starter_sword.name = "Recruit's Iron Broadsword"
		var starter_shield: ItemData = ItemGenerator.generate_item(1, 0, ItemData.Rarity.COMMON, ItemData.ItemType.OFFHAND)
		starter_shield.name = "Vanguard Oak Buckler"
		inventory.equipment[0] = starter_sword
		inventory.equipment[6] = starter_shield
		var hp_pot: Resource = load("res://src/Items/consumables/HealthPotion_Small.tres")
		var mp_pot: Resource = load("res://src/Items/consumables/StaminaPotion_Small.tres")
		if hp_pot is ItemData:
			inventory.add_to_bag(hp_pot as ItemData, 3)
		if mp_pot is ItemData:
			inventory.add_to_bag(mp_pot as ItemData, 2)
		inventory.inventory_changed.emit()
	_sync_avatar_equipment()
