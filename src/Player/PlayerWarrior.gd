extends PlayerBase
class_name PlayerWarrior
## The playable hero, whatever his job (see Job), wearing what he carries (WarriorAvatar).
## The keys are the defaults; every action can be moved on the bar (ActionBar).
## [LMB] Attack with the weapon in hand, timed by its kind (WeaponClass)
## [RMB] Block and parry with a shield or a one-handed weapon, parry only with a two-handed one
## [MMB] The special move of his job
## [Space] Combat Roll (one second of invincibility; Crushing Roll adds a slam at the end)

func _ready() -> void:
	melee_primary = true
	can_shoot = false
	can_melee = true

	var job := Job.of(Job.now())
	base_max_hp = job["hp"]
	hp = base_max_hp
	base_max_mp = job["mp"]
	mp = base_max_mp
	for stat: String in ["att", "def", "spd", "agility", "vit", "spirit"]:
		set("base_" + stat, job[stat])
	crit_chance = job["crit"]
	initial_base_melee_damage = 22.0

	perks = [{"text": str(job["special"]["name"]).to_upper(), "is_class_perk": true}]

	_setup_modular_avatar()
	super._ready()

	if inventory:
		if not inventory.inventory_changed.is_connected(_sync_avatar_equipment):
			inventory.inventory_changed.connect(_sync_avatar_equipment)
		_sync_avatar_equipment()

	_grant_starter_kit_if_fresh()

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
		if Camp.starter_level() > 1:
			level = Camp.starter_level()
			apply_level_growth()
			talents.sync_level(level)
		var job := Job.of(Job.now())
		inventory.equipment[0] = ItemGenerator.generate_item(Camp.starter_level(), 0, Camp.starter_rarity(), ItemData.ItemType.WEAPON, job["first_weapon"])
		if job["shield"]:
			inventory.equipment[6] = ItemGenerator.generate_item(Camp.starter_level(), 0, Camp.starter_rarity(), ItemData.ItemType.OFFHAND)
		var hp_pot: Resource = load("res://src/Items/consumables/HealthPotion_Small.tres")
		var mp_pot: Resource = load("res://src/Items/consumables/StaminaPotion_Small.tres")
		if hp_pot is ItemData:
			inventory.add_to_bag(hp_pot as ItemData, 3)
		if mp_pot is ItemData:
			inventory.add_to_bag(mp_pot as ItemData, 2)
		inventory.inventory_changed.emit()
		recalculate_stats()
		hp = max_hp
		fill_bar()
		StatBus.leveled_up.emit(level)
	_sync_avatar_equipment()
