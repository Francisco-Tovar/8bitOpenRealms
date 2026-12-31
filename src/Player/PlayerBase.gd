extends CharacterBody2D
class_name PlayerBase

class GroundShadowDrawer extends Node2D:
	var player_ref: PlayerBase = null
	func _draw() -> void:
		if not is_instance_valid(player_ref):
			return
		var sh_scale: float = 1.0
		var sh_alpha: float = 0.42
		if player_ref.is_dodging:
			var t: float = clampf(1.0 - (player_ref.dodge_timer / maxf(0.01, player_ref.dodge_duration)), 0.0, 1.0)
			var lift: float = sin(t * PI)
			sh_scale = lerpf(1.0, 0.58, lift)
			sh_alpha = lerpf(0.42, 0.22, lift)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.48) * sh_scale)
		draw_circle(Vector2.ZERO, 7.5, Color(0.0, 0.0, 0.0, sh_alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

var _shadow_node: GroundShadowDrawer = null

# --- BASE STATS (RotMG / SOUL Hybrid Style) ---
@export var base_max_hp: float = 160.0
@export var hp: float = 160.0
@export var base_max_mp: float = 100.0
@export var mp: float = 100.0

@export var base_att: int = 10  # Attack (Damage multiplier)
@export var base_def: int = 0   # Defense (Damage reduction)
@export var base_spd: int = 10  # Speed (Movement speed multiplier)
@export var base_dex: int = 10  # Dexterity (Attack speed multiplier)
@export var base_vit: int = 10  # Vitality (HP regen)
@export var base_wis: int = 10  # Wisdom (Stamina regen)

@export var crit_chance: float = 0.10
@export var crit_damage: float = 1.5

# --- TOTAL STATS (Calculated dynamically from Base + Equipment + Talents) ---
var max_hp: float = 160.0
var max_mp: float = 100.0
var att: int = 10
var def: int = 0
var spd: int = 10
var speed_scale: float = 1.0
var dex: int = 10
var vit: int = 10
var wis: int = 10
var base_melee_damage: float = 46.0
var base_ranged_damage: float = 15.0
var total_crit_chance: float = 0.10
var total_crit_damage: float = 1.50
var block_mitigation: float = 0.55
var block_cost_mult: float = 1.0
var slash_reach_mult: float = 1.0
var atk_speed_mult: float = 1.0
var mp_regen_mult: float = 1.0
var effective_dodge_cost: float = 35.0
var gold_mult: float = 1.0
var exp_mult: float = 1.0

# --- PROGRESSION STATS ---
@export var level: int = 1
@export var exp: float = 0.0
@export var exp_required: float = 100.0

# --- COMBAT STATS (Weapon Base) ---
@export var initial_base_melee_damage: float = 46.0
@export var initial_base_ranged_damage: float = 15.0

# --- ABILITY CONFIG (DASH / HEROIC LEAP) ---
@export var has_dodge_ability: bool = true
@export var dodge_duration: float = 0.22
@export var dodge_cost: float = 35.0

@export var can_shoot: bool = true
@export var can_melee: bool = true
@export var melee_primary: bool = false # Warrior sets true: LMB = Combo Melee, RMB = Shield Parry/Block

var is_dodging: bool = false
var is_dead: bool = false
var is_blocking: bool = false
var is_whirlwinding: bool = false
var dodge_timer: float = 0.0
var dodge_direction: Vector2 = Vector2.ZERO
var shoot_cooldown_timer: float = 0.0
var melee_cooldown_timer: float = 0.0
var whirlwind_cooldown_timer: float = 0.0
var parry_window_timer: float = 0.0
var empowered_strike_mult: float = 0.0
var bloodlust_timer: float = 0.0
var undying_cooldown_timer: float = 0.0

# Visual Shockwave Ring FX state
var _ring_fx_radius: float = 0.0
var _ring_fx_max_radius: float = 48.0
var _ring_fx_alpha: float = 0.0
var _ring_fx_color: Color = Color(1.0, 0.82, 0.28)

var gold: int = 0
var debug_invulnerable: bool = false
var iframe_timer: float = 0.0
var iframe_duration: float = 0.55
var knockback_velocity: Vector2 = Vector2.ZERO
var knockback_timer: float = 0.0
var last_chunk_pos: Vector2i = Vector2i(-999, -999)

# Node References
@onready var sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")
var avatar: WarriorAvatar = null
@onready var sword_pivot: Node2D = $SwordPivot
@onready var sword_area: Area2D = $SwordPivot/SwordArea
@onready var slash_vfx: Polygon2D = $SwordPivot/SwordArea/SlashVFX
@onready var sword_sprite: Sprite2D = $SwordPivot/SwordArea/SwordSprite
@onready var camera: Camera2D = $Camera2D

var is_swinging: bool = false
var _swing_direction: int = 1
var _combo_step: int = 0

var perks: Array[Dictionary] = []

@onready var inventory: InventoryComponent = InventoryComponent.new()
@onready var talents: TalentComponent = TalentComponent.new()

var healing_multiplier: float = 1.0
var ranged_damage_multiplier: float = 1.0

func _ready():
	if avatar == null and has_node("WarriorAvatar"):
		avatar = get_node("WarriorAvatar") as WarriorAvatar
	_shadow_node = GroundShadowDrawer.new()
	_shadow_node.name = "GroundShadow"
	_shadow_node.player_ref = self
	_shadow_node.z_index = -5
	_shadow_node.position = Vector2(0.0, 9.0)
	add_child(_shadow_node)
	add_child(inventory)
	add_child(talents)
	inventory.inventory_changed.connect(recalculate_stats)
	talents.talents_changed.connect(recalculate_stats)
	talents.sync_level(level)
	recalculate_stats()
	hp = max_hp
	mp = max_mp
	add_to_group("player")
	if StatBus:
		StatBus.hp_changed.emit(hp, max_hp)
		StatBus.mp_changed.emit(mp, max_mp)
		StatBus.stats_updated.emit(att, def, spd, dex, vit, wis)
		StatBus.gold_changed.emit(gold)
		StatBus.exp_changed.emit(exp, exp_required)
		StatBus.talent_points_changed.emit(talents.get_unspent_points())
	if WorldManager:
		WorldManager.update_grid.call_deferred(global_position)
	
	await get_tree().process_frame
	if is_inside_tree() and StatBus:
		StatBus.perks_updated.emit(perks)

func _draw():
	# Golden Parry / Shield Ward Aura (ground shadow is drawn by _shadow_node at z_index = -5)
	if is_blocking:
		var ward_col = Color(1.0, 0.86, 0.32, 0.72) if parry_window_timer > 0.0 else Color(0.38, 0.68, 1.0, 0.42)
		var r = 15.0 if parry_window_timer > 0.0 else 13.0
		draw_arc(Vector2(0, -2), r, 0.0, TAU, 28, ward_col, 1.8)

	# Bloodlust Berserker Aura
	if bloodlust_timer > 0.0:
		draw_arc(Vector2(0, 4), 12.0, 0.0, TAU, 24, Color(0.95, 0.25, 0.18, 0.45), 1.4)

	# Expanding Shockwave Ring (Parry / Whirlwind / Thunderous Leap / Undying)
	if _ring_fx_alpha > 0.01:
		var c = _ring_fx_color
		c.a = _ring_fx_alpha
		draw_arc(Vector2(0, -2), _ring_fx_radius, 0.0, TAU, 32, c, 2.5)
		var inner = c
		inner.a *= 0.25
		draw_circle(Vector2(0, -2), _ring_fx_radius * 0.85, inner)

func trigger_ring_fx(max_r: float, col: Color) -> void:
	_ring_fx_radius = 6.0
	_ring_fx_max_radius = max_r
	_ring_fx_alpha = 0.90
	_ring_fx_color = col
	queue_redraw()

func _process(delta: float) -> void:
	var needs_redraw := is_blocking or bloodlust_timer > 0.0 or is_dodging
	if _ring_fx_alpha > 0.01:
		_ring_fx_radius = lerpf(_ring_fx_radius, _ring_fx_max_radius, min(1.0, delta * 14.0))
		_ring_fx_alpha = max(0.0, _ring_fx_alpha - delta * 3.2)
		needs_redraw = true
	if needs_redraw:
		queue_redraw()
		if _shadow_node:
			_shadow_node.queue_redraw()

	if parry_window_timer > 0.0:
		parry_window_timer = max(0.0, parry_window_timer - delta)
	if bloodlust_timer > 0.0:
		bloodlust_timer = max(0.0, bloodlust_timer - delta)
	if undying_cooldown_timer > 0.0:
		undying_cooldown_timer = max(0.0, undying_cooldown_timer - delta)
	if whirlwind_cooldown_timer > 0.0:
		whirlwind_cooldown_timer = max(0.0, whirlwind_cooldown_timer - delta)
	if melee_cooldown_timer > 0.0:
		melee_cooldown_timer = max(0.0, melee_cooldown_timer - delta)

	# Regenerate Stamina (Wisdom + Battle Breathing talent)
	var old_mp = mp
	if not is_blocking:
		var mp_regen = (4.0 + wis * 0.55) * mp_regen_mult
		mp = min(max_mp, mp + mp_regen * delta)
	else:
		# Gentle stamina drain while holding shield guard
		var drain = 8.0 * block_cost_mult * delta
		mp = max(0.0, mp - drain)
		if mp <= 0.5:
			_stop_blocking()
	
	if mp != old_mp and StatBus:
		StatBus.mp_changed.emit(mp, max_mp)
	
	# Regenerate HP (Vitality)
	var old_hp = hp
	if hp < max_hp and hp > 0:
		var hp_regen = vit * 0.22
		hp = min(max_hp, hp + hp_regen * delta)
		if hp != old_hp and StatBus:
			StatBus.hp_changed.emit(hp, max_hp)

func recalculate_stats():
	var eq_stats = inventory.get_equipment_stats()
	var tal_mods = talents.get_stat_modifiers() if talents else {}

	att = base_att + int(eq_stats["att"]) + int(tal_mods.get("att", 0))
	def = base_def + int(eq_stats["def"]) + int(tal_mods.get("def", 0))
	spd = base_spd + int(eq_stats["spd"]) + int(tal_mods.get("spd", 0))
	dex = base_dex + int(eq_stats["dex"]) + int(tal_mods.get("dex", 0))
	vit = base_vit + int(eq_stats["vit"]) + int(tal_mods.get("vit", 0))
	wis = base_wis + int(eq_stats["wis"]) + int(tal_mods.get("wis", 0))

	var raw_hp = base_max_hp + float(eq_stats["max_hp"]) + float(tal_mods.get("flat_hp", 0.0))
	max_hp = round(raw_hp * (1.0 + float(tal_mods.get("hp_pct", 0.0))))
	max_mp = round(base_max_mp + float(eq_stats["max_mp"]) + float(tal_mods.get("flat_mp", 0.0)))

	var raw_melee = initial_base_melee_damage + float(eq_stats["base_melee_damage"])
	base_melee_damage = raw_melee * (1.0 + float(tal_mods.get("melee_pct", 0.0)))
	base_ranged_damage = initial_base_ranged_damage + float(eq_stats["base_ranged_damage"])

	total_crit_chance = clampf(crit_chance + float(eq_stats.get("crit_bonus", 0.0)) + float(tal_mods.get("crit_chance", 0.0)), 0.0, 0.85)
	total_crit_damage = crit_damage + float(tal_mods.get("crit_damage", 0.0))
	block_mitigation = clampf(0.55 + float(eq_stats.get("block_bonus", 0.0)) + float(tal_mods.get("block_reduction", 0.0)), 0.35, 0.90)
	block_cost_mult = float(tal_mods.get("block_cost_mult", 1.0))
	slash_reach_mult = 1.0 + float(tal_mods.get("slash_reach_pct", 0.0))
	var dex_bonus_pct: float = maxf(0.0, float(dex - 10) * 0.005)
	atk_speed_mult = minf(1.50, 1.0 + dex_bonus_pct + float(tal_mods.get("atk_speed_pct", 0.0)))
	healing_multiplier = float(tal_mods.get("potion_mult", 1.0))
	mp_regen_mult = float(tal_mods.get("mp_regen_mult", 1.0))
	effective_dodge_cost = max(10.0, dodge_cost - float(tal_mods.get("dodge_cost_reduction", 0.0)))
	gold_mult = float(tal_mods.get("gold_mult", 1.0))
	exp_mult = float(tal_mods.get("exp_mult", 1.0))
	
	hp = min(hp, max_hp)
	mp = min(mp, max_mp)
	
	if StatBus:
		StatBus.stats_updated.emit(att, def, spd, dex, vit, wis)
		StatBus.hp_changed.emit(hp, max_hp)
		StatBus.mp_changed.emit(mp, max_mp)

func take_damage(amount: float, source_pos: Vector2 = Vector2.ZERO, should_knockback: bool = true, attacker: Node = null):
	if is_dead or debug_invulnerable or iframe_timer > 0 or is_dodging: return

	# 1. TIMED SWORD / SHIELD PARRY CHECK!
	if is_blocking and parry_window_timer > 0.0:
		_trigger_parry_success(source_pos, attacker)
		return

	var incoming := amount
	# 2. Active Shield Block mitigation
	if is_blocking:
		incoming *= (1.0 - block_mitigation)
		if StatBus:
			StatBus.spawn_text.emit(global_position + Vector2(0, -10), "BLOCKED", Color(0.45, 0.75, 1.0), false)

	# 3. Unbreakable Talent (damage reduction below 50% HP)
	if talents and (hp / max(1.0, max_hp)) <= 0.50:
		var unb_rank = talents.get_rank("unbreakable")
		if unb_rank > 0:
			incoming *= max(0.40, 1.0 - float(unb_rank) * 0.08)

	var final_damage = max(1.0, incoming - float(def) * 0.65)

	# 4. Spiked Mail (Thorns retaliation)
	if talents:
		var thorns_rank = talents.get_rank("thorns")
		if thorns_rank > 0:
			var thorn_dmg = (12.0 + float(def) * 0.50) * float(thorns_rank)
			_apply_retaliation(source_pos, thorn_dmg, attacker)

	# 5. Undying Warlord Keystone (cheat fatal blow every 60s)
	if hp - final_damage <= 0.0 and talents and talents.get_rank("undying_rage") > 0 and undying_cooldown_timer <= 0.0:
		undying_cooldown_timer = 60.0
		hp = max(1.0, max_hp * 0.35)
		iframe_timer = 2.0
		trigger_ring_fx(64.0, Color(1.0, 0.55, 0.15))
		_deal_aoe_damage(global_position, 60.0, base_melee_damage * 1.5, 220.0)
		apply_screenshake(7.0, 0.3)
		if StatBus:
			StatBus.hp_changed.emit(hp, max_hp)
			StatBus.spawn_text.emit(global_position, "UNDYING WARLORD!", Color.GOLD, true)
		return

	hp = max(0.0, hp - final_damage)
	iframe_timer = iframe_duration * (0.45 if is_blocking else 1.0)
	
	if should_knockback and not is_blocking and source_pos != Vector2.ZERO:
		var dir = (global_position - source_pos).normalized()
		apply_knockback(dir, 185.0)
		
	apply_screenshake(3.5, 0.18)
	if StatBus:
		StatBus.hp_changed.emit(hp, max_hp)
		StatBus.spawn_text.emit(global_position, str(int(round(final_damage))), Color(1.0, 0.30, 0.30), false)
	
	if hp <= 0.0:
		_die()
		return
	
	if avatar:
		avatar.flash_hit()
	if sprite and sprite.visible:
		var tween = create_tween()
		tween.tween_property(sprite, "modulate", Color(6, 6, 6, 1), 0.05)
		tween.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.06)

func _trigger_parry_success(source_pos: Vector2, _attacker: Node = null) -> void:
	parry_window_timer = 0.0
	iframe_timer = 0.35
	restore_stamina(12.0)
	apply_screenshake(5.5, 0.18)
	trigger_ring_fx(54.0, Color(1.0, 0.88, 0.30))
	if avatar:
		avatar.play_parry_burst()
	if AudioManager:
		AudioManager.play_sword_swing()
	if StatBus:
		StatBus.spawn_text.emit(global_position + Vector2(0, -14), "PARRY!", Color.GOLD, true)

	var riposte_rank = talents.get_rank("riposte") if talents else 0
	var slam_rank = talents.get_rank("concussive_bash") if talents else 0
	var aegis_rank = talents.get_rank("aegis_of_kings") if talents else 0

	var shock_mult = 0.65 + float(riposte_rank) * 0.75
	_deal_aoe_damage(global_position, 52.0, base_melee_damage * shock_mult, 220.0)

	if slam_rank > 0:
		empowered_strike_mult = float(slam_rank) * 0.45

	if aegis_rank > 0:
		iframe_timer = 1.0
		# Vaporize enemy projectiles within 72px!
		if BulletManager:
			for i in range(BulletManager.bullets.size() - 1, -1, -1):
				var b = BulletManager.bullets[i]
				if not b.is_player_bullet and b.pos.distance_to(global_position) <= 72.0:
					BulletManager.bullets.remove_at(i)
	elif source_pos != Vector2.ZERO:
		var dir = (source_pos - global_position).normalized()
		if BulletManager and dir != Vector2.ZERO:
			BulletManager.spawn_bullet(global_position, dir, 260.0, true, 0.8, base_melee_damage * 0.9, null, true)

func _apply_retaliation(source_pos: Vector2, dmg: float, attacker: Node = null) -> void:
	if is_instance_valid(attacker) and attacker.has_method("take_damage"):
		attacker.take_damage(dmg)
		if StatBus:
			StatBus.spawn_text.emit(attacker.global_position, str(int(dmg)), Color.ORANGE, false)
		return
	if source_pos == Vector2.ZERO: return
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.global_position.distance_to(global_position) <= 44.0:
			if e.has_method("take_damage"):
				e.take_damage(dmg)
				if StatBus:
					StatBus.spawn_text.emit(e.global_position, str(int(dmg)), Color.ORANGE, false)
			break

func _deal_aoe_damage(center: Vector2, radius: float, raw_base_dmg: float, kb_force: float) -> int:
	var hits := 0
	var targets = get_tree().get_nodes_in_group("enemies")
	targets.append_array(get_tree().get_nodes_in_group("destructible"))
	for body in targets:
		if not is_instance_valid(body): continue
		if body.global_position.distance_to(center) <= radius:
			var dmg_data = get_damage_data(raw_base_dmg, body)
			if body.has_method("take_damage"):
				var was_alive = ("is_dead" in body and not body.is_dead)
				body.take_damage(dmg_data.damage)
				hits += 1
				if StatBus:
					StatBus.spawn_text.emit(body.global_position, dmg_data.text, dmg_data.color, dmg_data.is_crit)
					if not body.is_in_group("destructible"):
						StatBus.spawn_blood.emit(body.global_position, int(dmg_data.damage))
				if was_alive and ("is_dead" in body and body.is_dead):
					_on_enemy_slain()
			if kb_force > 0.0 and body.has_method("knockback"):
				var kb_dir = (body.global_position - center).normalized()
				if kb_dir == Vector2.ZERO: kb_dir = Vector2.RIGHT
				body.knockback(kb_dir, kb_force)
	return hits

func _on_enemy_slain() -> void:
	if talents and talents.get_rank("bloodlust") > 0:
		heal(max_hp * 0.06)
		bloodlust_timer = 4.0

func _die():
	if is_dead: return
	is_dead = true
	set_process(false)
	set_physics_process(false)
	set_process_unhandled_input(false)
	if BulletManager:
		BulletManager.bullets.clear()
	if inventory:
		inventory.clear_bag()
	if StatBus:
		StatBus.session_fail.emit()
	queue_free()

func heal(amount: float):
	var final_amount = amount * healing_multiplier
	hp = min(max_hp, hp + final_amount)
	if StatBus:
		StatBus.hp_changed.emit(hp, max_hp)
		StatBus.spawn_text.emit(global_position, "+" + str(int(round(final_amount))), Color(0.32, 0.95, 0.45), false)

func restore_stamina(amount: float):
	var final_amount = amount * healing_multiplier
	mp = min(max_mp, mp + final_amount)
	if StatBus:
		StatBus.mp_changed.emit(mp, max_mp)
		StatBus.spawn_text.emit(global_position, "+" + str(int(round(final_amount))) + " STAM", Color.SKY_BLUE, false)

func gain_exp(amount: float):
	var final_exp = amount * exp_mult
	exp += final_exp
	while exp >= exp_required:
		exp -= exp_required
		level_up()
	if StatBus:
		StatBus.exp_changed.emit(exp, exp_required)
		StatBus.spawn_text.emit(global_position, "+" + str(int(round(final_exp))) + " XP", Color.DEEP_SKY_BLUE, false)

func level_up():
	level += 1
	exp_required = floor(100.0 * pow(level, 1.35))
	
	base_max_hp *= 1.20
	initial_base_melee_damage *= 1.25
	initial_base_ranged_damage *= 1.20
	
	base_att += 2
	base_def += 1
	base_spd += 1
	base_dex += 1
	base_vit += 2
	base_wis += 1
	
	if talents:
		talents.sync_level(level)
	recalculate_stats()
	hp = max_hp
	mp = max_mp
	trigger_ring_fx(56.0, Color.GOLD)
	
	if StatBus:
		StatBus.hp_changed.emit(hp, max_hp)
		StatBus.mp_changed.emit(mp, max_mp)
		StatBus.leveled_up.emit(level)
		StatBus.spawn_text.emit(global_position, "LEVEL UP! Lv." + str(level) + " (+1 Talent Pt)", Color.GOLD, true)

func debug_change_level(delta: int):
	if delta > 0:
		level_up()
	else:
		if level <= 1: return
		level -= 1
		exp_required = floor(100.0 * pow(level, 1.35))
		
		base_max_hp = base_max_hp / 1.20
		initial_base_melee_damage = initial_base_melee_damage / 1.25
		initial_base_ranged_damage = initial_base_ranged_damage / 1.20
		
		base_att -= 2
		base_def -= 1
		base_spd -= 1
		base_dex -= 1
		base_vit -= 2
		base_wis -= 1
		
		if talents:
			talents.sync_level(level)
		recalculate_stats()
		hp = min(hp, max_hp)
		if StatBus:
			StatBus.hp_changed.emit(hp, max_hp)
			StatBus.leveled_up.emit(level)
			StatBus.exp_changed.emit(exp, exp_required)
			StatBus.spawn_text.emit(global_position, "LVL DOWN: " + str(level), Color.SILVER, true)

func collect_gold(amount: int):
	var final_gold = max(1, int(round(float(amount) * gold_mult)))
	gold += final_gold
	if StatBus:
		StatBus.gold_changed.emit(gold)
	if AudioManager:
		AudioManager.play_pickup()

func get_damage_data(base_val: float, target: Node = null, variance: float = 0.1) -> Dictionary:
	var scaled_base_val = base_val + (att * 0.65)
	var base = scaled_base_val * randf_range(1.0 - variance, 1.0 + variance)

	# Empowered strike from Shield Slam parry
	if empowered_strike_mult > 0.0:
		base *= (1.0 + empowered_strike_mult)
		empowered_strike_mult = 0.0

	# Executioner bonus vs enemies below 40% HP
	if talents and is_instance_valid(target) and "hp" in target and "max_hp" in target:
		var exec_rank = talents.get_rank("executioner")
		if exec_rank > 0 and float(target.max_hp) > 0.0 and (float(target.hp) / float(target.max_hp)) < 0.40:
			base *= (1.0 + float(exec_rank) * 0.18)

	var is_crit = randf() < total_crit_chance
	var final = base * (total_crit_damage if is_crit else 1.0)
	final = max(1.0, final)
	
	return {
		"damage": final,
		"is_crit": is_crit,
		"color": Color(1.0, 0.78, 0.20) if is_crit else Color.WHITE,
		"text": str(int(round(final))) + ("!" if is_crit else "")
	}

func apply_screenshake(intensity: float, duration: float):
	if not camera: return
	var tween = create_tween()
	for i in range(max(1, int(duration / 0.05))):
		var offset = Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity))
		tween.tween_property(camera, "offset", offset, 0.05)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.05)

func _physics_process(delta: float) -> void:
	if shoot_cooldown_timer > 0:
		shoot_cooldown_timer -= delta

	var tempo_mult = atk_speed_mult * (1.25 if bloodlust_timer > 0.0 else 1.0)

	# Primary Action (LMB): Melee Combo for Warrior, Ranged Knife for Knight
	if melee_primary:
		if can_melee and Input.is_action_pressed("shoot") and not is_swinging and not is_whirlwinding and not is_blocking and melee_cooldown_timer <= 0.0:
			_swing_sword(0.0) # Primary melee combo costs 0 Stamina!
			melee_cooldown_timer = maxf(0.24, 0.42 / tempo_mult)
	else:
		if can_shoot and Input.is_action_pressed("shoot") and shoot_cooldown_timer <= 0.0:
			_shoot()
			shoot_cooldown_timer = max(0.05, (0.28 * (10.0 / float(max(1, dex)))) / tempo_mult)

	# Secondary Action (RMB): Shield Parry/Block for Warrior, Heavy Sword Sweep for Knight
	if melee_primary:
		if can_melee:
			if Input.is_action_just_pressed("shoot_secondary") and mp >= 5.0 and not is_dodging:
				_start_blocking()
			elif is_blocking and not Input.is_action_pressed("shoot_secondary"):
				_stop_blocking()
	else:
		if can_melee and Input.is_action_just_pressed("shoot_secondary") and (mp >= 25.0 or debug_invulnerable) and not is_swinging:
			_swing_sword(25.0)
		
	var move_mult = speed_scale * (1.25 if bloodlust_timer > 0.0 else 1.0)
	var current_move_speed = (55.0 + (spd * 5.0)) * move_mult
	var current_dodge_speed = (165.0 + (spd * 14.0)) * speed_scale

	if is_dodging:
		dodge_timer -= delta
		velocity = dodge_direction * current_dodge_speed
		if dodge_timer <= 0.0:
			is_dodging = false
			_on_dodge_landed()
	else:
		var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if is_blocking or (melee_primary and is_swinging):
			velocity = Vector2.ZERO
			_update_movement_animation()
			if not is_blocking and has_dodge_ability and Input.is_action_just_pressed("dodge") and (mp >= effective_dodge_cost or debug_invulnerable):
				var cancel_dir = input_dir
				if cancel_dir == Vector2.ZERO:
					cancel_dir = (get_global_mouse_position() - global_position).normalized()
				if cancel_dir != Vector2.ZERO:
					_perform_dodge(cancel_dir)
		else:
			velocity = input_dir.normalized() * current_move_speed
			
			_update_movement_animation()
				
			if not Input.is_action_pressed("shoot") and not Input.is_action_pressed("shoot_secondary"):
				if velocity.x > 0.1:
					_set_facing_left(false)
				elif velocity.x < -0.1:
					_set_facing_left(true)

			if has_dodge_ability and Input.is_action_just_pressed("dodge") and (mp >= effective_dodge_cost or debug_invulnerable):
				var dash_dir = input_dir
				if dash_dir == Vector2.ZERO:
					dash_dir = (get_global_mouse_position() - global_position).normalized()
				if dash_dir != Vector2.ZERO:
					_perform_dodge(dash_dir)
			
	if knockback_timer > 0:
		knockback_timer -= delta
		velocity = knockback_velocity
		
	move_and_slide()
	
	var c_size = WorldManager.chunk_size if WorldManager else 256.0
	var current_chunk = Vector2i(floor(global_position.x / c_size), floor(global_position.y / c_size))
	if current_chunk != last_chunk_pos:
		last_chunk_pos = current_chunk
		if WorldManager and WorldManager.has_method("update_grid"):
			WorldManager.update_grid(global_position)
	
	if iframe_timer > 0:
		iframe_timer -= delta
		modulate.a = 0.55 if Engine.get_frames_drawn() % 4 < 2 else 1.0
	else:
		modulate.a = 1.0
		_check_enemy_contact()

func _set_facing_left(left: bool) -> void:
	if avatar:
		avatar.set_facing_left(left)
	if sprite:
		sprite.flip_h = left

func _update_movement_animation() -> void:
	if is_dodging:
		if avatar:
			avatar.set_anim_state("leap")
		return
	if is_blocking:
		if avatar:
			avatar.set_blocking(true)
		return
	if velocity.length() > 0.5:
		if avatar:
			avatar.set_anim_state("walk")
		if not is_swinging and not is_whirlwinding and sprite and sprite.visible and sprite.sprite_frames and sprite.sprite_frames.has_animation("walk"):
			sprite.play("walk")
	else:
		if avatar:
			avatar.set_anim_state("idle")
		if not is_swinging and not is_whirlwinding and sprite and sprite.visible and sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
			sprite.play("idle")

func _start_blocking() -> void:
	is_blocking = true
	parry_window_timer = 0.30 # 300ms SOUL-style Sword/Shield Parry window!
	var mouse_dir: Vector2 = (get_global_mouse_position() - global_position)
	if absf(mouse_dir.x) > 0.5:
		_set_facing_left(mouse_dir.x < 0.0)
	if avatar:
		avatar.set_blocking(true)
	if sprite and sprite.visible and sprite.sprite_frames and sprite.sprite_frames.has_animation("block"):
		sprite.play("block")
	queue_redraw()

func _stop_blocking() -> void:
	if not is_blocking: return
	is_blocking = false
	parry_window_timer = 0.0
	if avatar:
		avatar.set_blocking(false)
	queue_redraw()

func _perform_dodge(direction: Vector2):
	_stop_blocking()
	if not debug_invulnerable:
		mp = max(0.0, mp - effective_dodge_cost)
		if StatBus:
			StatBus.mp_changed.emit(mp, max_mp)
	is_dodging = true
	dodge_timer = dodge_duration
	dodge_direction = direction.normalized()
	if absf(dodge_direction.x) > 0.1:
		_set_facing_left(dodge_direction.x < 0.0)
	if avatar:
		avatar.play_leap(dodge_duration)
	if sprite and sprite.visible and sprite.sprite_frames and sprite.sprite_frames.has_animation("leap"):
		sprite.play("leap")
	if AudioManager:
		AudioManager.play_dash()

func _on_dodge_landed() -> void:
	if avatar:
		avatar.set_anim_state("idle")
	if talents:
		var leap_rank = talents.get_rank("thunderous_leap")
		if leap_rank > 0:
			var slam_dmg = base_melee_damage * (0.65 * float(leap_rank))
			trigger_ring_fx(46.0, Color(0.95, 0.72, 0.25))
			_deal_aoe_damage(global_position, 46.0, slam_dmg, 180.0)
			apply_screenshake(4.0, 0.14)

func perform_whirlwind() -> void:
	if not can_melee or is_whirlwinding or is_dodging or whirlwind_cooldown_timer > 0.0:
		return
	var ww_rank = talents.get_rank("whirlwind_mastery") if talents else 0
	var cost = max(8.0, 26.0 - float(ww_rank) * 5.0)
	if not debug_invulnerable and mp < cost:
		if StatBus:
			StatBus.spawn_text.emit(global_position, "Need Stamina!", Color.SKY_BLUE, false)
		return

	_stop_blocking()
	if not debug_invulnerable:
		mp = max(0.0, mp - cost)
		if StatBus:
			StatBus.mp_changed.emit(mp, max_mp)

	is_whirlwinding = true
	whirlwind_cooldown_timer = 1.4
	var mult = 0.85 + float(ww_rank) * 0.22
	var radius = 44.0 * slash_reach_mult

	if avatar:
		avatar.play_whirlwind(0.36)
	if sprite and sprite.visible and sprite.sprite_frames and sprite.sprite_frames.has_animation("whirlwind"):
		sprite.play("whirlwind")
	if AudioManager:
		AudioManager.play_sword_swing()

	# Two 360-degree cyclone pulses across 0.36s
	trigger_ring_fx(radius, Color(1.0, 0.80, 0.24))
	_deal_aoe_damage(global_position, radius, base_melee_damage * mult, 130.0)
	apply_screenshake(4.5, 0.15)
	await get_tree().create_timer(0.18).timeout
	if not is_inside_tree() or is_dead:
		is_whirlwinding = false
		return
	if AudioManager:
		AudioManager.play_sword_swing()
	trigger_ring_fx(radius * 1.08, Color(1.0, 0.62, 0.18))
	_deal_aoe_damage(global_position, radius * 1.05, base_melee_damage * mult, 170.0)
	await get_tree().create_timer(0.16).timeout
	is_whirlwinding = false

func _check_enemy_contact():
	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()
		if collider and collider.is_in_group("enemies"):
			var kb_dir = (global_position - collider.global_position).normalized()
			if not is_blocking:
				apply_knockback(kb_dir, 185.0)
			if collider.has_method("knockback"):
				collider.knockback(-kb_dir, 110.0)
				
			if not debug_invulnerable and iframe_timer <= 0:
				var e_mult = float(collider.get("damage_multiplier")) if "damage_multiplier" in collider else 1.0
				var dmg = randf_range(7.0, 12.0) * e_mult
				take_damage(dmg, collider.global_position, false, collider)
			break

func apply_knockback(dir: Vector2, force: float):
	knockback_velocity = dir * force
	knockback_timer = 0.14

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		# [Q]: Warrior/Knight Whirlwind Spin ability!
		if event.physical_keycode == KEY_Q:
			perform_whirlwind()
		# [1] & [2] (or E): Quick-drink Health / Stamina Potions from anywhere in bag!
		elif event.physical_keycode == KEY_1:
			if not inventory.use_first_consumable(true, self) and StatBus:
				StatBus.spawn_text.emit(global_position, "No Health Potion!", Color(1.0, 0.45, 0.45), false)
		elif event.physical_keycode == KEY_2 or event.physical_keycode == KEY_E:
			if not inventory.use_first_consumable(false, self) and StatBus:
				StatBus.spawn_text.emit(global_position, "No Stamina Potion!", Color.SKY_BLUE, false)
			
		elif event.keycode == KEY_F1:
			debug_invulnerable = !debug_invulnerable
			var msg = "INVULNERABILITY: " + ("ON" if debug_invulnerable else "OFF")
			print(msg)
			if StatBus:
				StatBus.spawn_text.emit(global_position, msg, Color.YELLOW, true)
				StatBus.artifact_equipped.emit(debug_invulnerable)
		
		if debug_invulnerable:
			if event.keycode == KEY_PLUS or event.keycode == KEY_KP_ADD:
				debug_change_level(1)
			elif event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
				debug_change_level(-1)

func _swing_sword(stamina_cost: float = 0.0):
	is_swinging = true
	if stamina_cost > 0.0 and not debug_invulnerable:
		mp = max(0.0, mp - stamina_cost)
		if StatBus:
			StatBus.mp_changed.emit(mp, max_mp)
	
	if AudioManager:
		AudioManager.play_sword_swing()
	
	var mouse_pos: Vector2 = get_global_mouse_position()
	var to_mouse: Vector2 = mouse_pos - global_position
	var base_angle: float = to_mouse.angle()
	if absf(to_mouse.x) > 0.5:
		_set_facing_left(to_mouse.x < 0.0)

	_combo_step = (_combo_step + 1) % 3
	_play_melee_combo_sprite_anim(_combo_step)
	
	_swing_direction *= -1
	var swing_dur: float = maxf(0.19, 0.28 / atk_speed_mult)
	if avatar:
		var local_aim_angle: float = atan2(to_mouse.y, maxf(0.001, absf(to_mouse.x)))
		avatar.play_swing(_combo_step, local_aim_angle, swing_dur)
	var start_angle: float = base_angle - (PI / 1.9 * _swing_direction)
	var end_angle: float = base_angle + (PI / 1.9 * _swing_direction)
	
	sword_pivot.rotation = start_angle
	sword_area.position.x = 22.0 * slash_reach_mult
	sword_area.scale = Vector2(slash_reach_mult, float(_swing_direction) * slash_reach_mult)
	
	slash_vfx.visible = (avatar == null) # Hide legacy Polygon2D slash when modular WarriorAvatar is active!
	sword_sprite.visible = (not melee_primary) and (avatar == null) # WarriorAvatar sweeps the actual equipped weapon!
	slash_vfx.color = Color(1.0, 0.88, 0.42, 0.85) if empowered_strike_mult > 0.0 else Color(1.0, 0.96, 0.82, 0.72)
	slash_vfx.modulate.a = 0.65
	sword_sprite.modulate.a = 1.0
	slash_vfx.scale = Vector2(0.35, 0.35)
	
	var hit_enemies: Array = []
	var combo_bonus_mult = 1.22 if _combo_step == 2 else 1.0 # 3rd hit finisher hits 22% harder!
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(sword_pivot, "rotation", end_angle, swing_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(slash_vfx, "scale", Vector2(1.55, 1.55), swing_dur * 0.75)
	tween.tween_property(slash_vfx, "modulate:a", 0.0, swing_dur).set_delay(swing_dur * 0.45)
	if sword_sprite.visible:
		tween.tween_property(sword_sprite, "modulate:a", 0.0, swing_dur * 0.75).set_delay(swing_dur * 0.45)
	
	sword_area.monitoring = true
	
	var timer = 0.0
	while timer < swing_dur:
		if not is_inside_tree() or is_dead:
			is_swinging = false
			return
		var bodies = sword_area.get_overlapping_bodies()
		for body in bodies:
			if (body.is_in_group("enemies") or body.is_in_group("destructible")) and not hit_enemies.has(body):
				hit_enemies.append(body)
				var dmg_data = get_damage_data(base_melee_damage * combo_bonus_mult, body)
				if body.has_method("take_damage"):
					var was_alive = ("is_dead" in body and not body.is_dead)
					body.take_damage(dmg_data.damage)
					if avatar:
						avatar.play_hit_impact(dmg_data.is_crit or _combo_step == 2)
					apply_screenshake(5.0 if dmg_data.is_crit else 3.2, 0.12)
					if StatBus:
						StatBus.spawn_text.emit(body.global_position, dmg_data.text, dmg_data.color, dmg_data.is_crit)
						if not body.is_in_group("destructible"):
							StatBus.spawn_blood.emit(body.global_position, int(dmg_data.damage))
					if was_alive and ("is_dead" in body and body.is_dead):
						_on_enemy_slain()
						
				if body.has_method("knockback"):
					var kb_dir = (body.global_position - global_position).normalized()
					body.knockback(kb_dir, 155.0 * slash_reach_mult)
		
		await get_tree().process_frame
		if not is_inside_tree():
			is_swinging = false
			return
		timer += get_process_delta_time()
	
	sword_area.monitoring = false
	slash_vfx.visible = false
	sword_sprite.visible = false
	is_swinging = false

func _play_melee_combo_sprite_anim(step: int) -> void:
	if not sprite or not sprite.visible or not sprite.sprite_frames: return
	var anim_name = "attack_" + str(step + 1)
	if sprite.sprite_frames.has_animation(anim_name):
		sprite.play(anim_name)
	elif sprite.sprite_frames.has_animation("attack"):
		sprite.play("attack")

func _shoot():
	var mouse_pos = get_global_mouse_position()
	var dir = (mouse_pos - global_position).normalized()
	
	if dir.x > 0:
		_set_facing_left(false)
	elif dir.x < 0:
		_set_facing_left(true)

	if BulletManager:
		if AudioManager:
			AudioManager.play_player_shoot()
		var dmg_data = get_damage_data(base_ranged_damage)
		var final_damage = dmg_data.damage * ranged_damage_multiplier
		var bullet_speed = 230.0
		var max_range = 185.0 # Upgraded from 128px so ranged attacks match on-screen threats!
		var dynamic_lifetime = max_range / bullet_speed
		BulletManager.spawn_bullet(global_position, dir, bullet_speed, true, dynamic_lifetime, final_damage, null, dmg_data.is_crit)

func drop_item_on_floor(item: ItemData, is_equip: bool, idx: int):
	var count = 1
	if not is_equip:
		count = int(inventory.bag[idx]["count"])
		if count <= 0: count = 1
		
	var dropped_scene = preload("res://src/Items/DroppedItem.tscn")
	var base_dir = (get_global_mouse_position() - global_position).normalized()
	if base_dir == Vector2.ZERO:
		base_dir = Vector2.RIGHT
	
	if is_equip:
		inventory.equipment[idx] = null
	else:
		inventory.bag[idx] = {"item": null, "count": 0}
		
	inventory.inventory_changed.emit()
	
	for i in range(count):
		var dropped_inst = dropped_scene.instantiate()
		dropped_inst.global_position = global_position
		get_parent().add_child(dropped_inst)
		dropped_inst.setup_item(item)
		
		var angle_offset = randf_range(-0.35, 0.35)
		var dist_offset = randf_range(-12.0, 12.0)
		var throw_dir = base_dir.rotated(angle_offset)
		var target_pos = global_position + throw_dir * (56.0 + dist_offset)
		dropped_inst.launch_item(global_position, target_pos)
	
	if StatBus:
		var text = "Dropped " + item.name
		if count > 1:
			text += " x" + str(count)
		StatBus.spawn_text.emit(global_position, text, Color.GOLDENROD, true)
