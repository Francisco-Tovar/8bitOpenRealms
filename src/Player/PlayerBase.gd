extends CharacterBody2D
class_name PlayerBase

signal foe_slain(at: Vector2, by_crit: bool)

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
			match Escape.id():
				"roll", "leap":
					sh_scale = lerpf(1.0, 0.6 if Escape.id() == "leap" else 0.8, lift)
					sh_alpha = lerpf(0.42, 0.32, lift)
				"vanish", "lich":
					sh_scale = 0.8
					sh_alpha = 0.16
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.48) * sh_scale)
		draw_circle(Vector2.ZERO, 7.5, Color(0.0, 0.0, 0.0, sh_alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

var _shadow_node: GroundShadowDrawer = null

# --- BASE STATS (RotMG / SOUL Hybrid Style) ---
@export var base_max_hp: float = 160.0
@export var hp: float = 160.0
@export var base_max_mp: float = 100.0
@export var mp: float = 100.0

@export var base_att: int = 10  # His main stat: strength, dexterity or intellect (Attributes)
@export var base_def: int = 0   # Defense (Damage reduction)
@export var base_spd: int = 10  # Speed (Movement speed multiplier)
@export var base_agility: int = 10  # Agility (attack speed)
@export var base_vit: int = 10  # Vitality (HP regen)
@export var base_spirit: int = 10  # Spirit (how fast stamina returns, or rage and bloodlust build)

@export var crit_chance: float = 0.10
@export var crit_damage: float = 1.5

# --- TOTAL STATS (Calculated dynamically from Base + Equipment + Talents) ---
var max_hp: float = 160.0
var max_mp: float = 100.0
var att: int = 10 # His main stat, with what the other two add
var def: int = 0
var spd: int = 10
var speed_scale: float = 1.0
var agility: int = 10
var vit: int = 10
var spirit: int = 10
var base_melee_damage: float = 46.0
var base_ranged_damage: float = 15.0
var total_crit_chance: float = 0.10
var total_crit_damage: float = 1.50
var block_mitigation: float = 0.55
var block_cost_mult: float = 1.0
var slash_reach_mult: float = 1.0
var atk_speed_mult: float = 1.0
var mp_regen_mult: float = 1.0
var effective_dodge_cost: float = 50.0
var hit_damage: float = 0.0 # One plain swing of the current weapon
var melee_cooldown: float = 0.48 # Seconds between swings
var damage_per_second: float = 0.0
var move_speed: float = 105.0
var roll_wait: float = 1.5 # Seconds from the end of one roll to the next
var spirit_worth: float = 10.0 # Spirit measured against his level
var block_arc: float = BASE_BLOCK_ARC
var gold_mult: float = 1.0
var exp_mult: float = 1.0

# --- PROGRESSION STATS ---
@export var level: int = 1
@export var exp: float = 0.0
@export var exp_required: float = 100.0

# --- COMBAT STATS (Weapon Base) ---
@export var initial_base_melee_damage: float = 46.0
@export var initial_base_ranged_damage: float = 15.0

# --- ABILITY CONFIG (COMBAT ROLL) ---
@export var has_dodge_ability: bool = true
# What happens is up to his job (Escape); in the code all of them count as a roll
const ROLL_REGEN_PAUSE := 0.8 # Stamina stays flat for this long after rolling

# --- THE BAR OF THE BARBARIAN AND THE ASSASSIN (Job "bar") ---
const BUILD_RATE := 14.0 # Per second of steady hitting, whatever the weapon
const PAIN_RATE := 60.0 # Rage for losing all his health once
const CALM_AFTER := 5.0 # Seconds without a fight until the bar fades ...
const FADE_RATE := 8.0 # ... by this much per second

const DUAL_TEMPO := 1.25
const DUAL_DAMAGE := 1.35
const CHARGE_TIME := 1.0 # Until a held shot is at full strength

# --- DIRECTIONAL GUARD ---
const BASE_BLOCK_ARC := 120.0 # Degrees, centred on where the hero looks
const SHIELD_PARRY := 0.30 # The first moments of a raised guard; after that it blocks
const TWO_HAND_PARRY := 0.50 # A two-handed weapon only parries: this long, then he is open again
const PARRY_RECOVERY := 0.35 # After a two-handed parry that caught nothing, so it cannot be spammed
const PICKUP_REACH := 64.0
var pickup_reach := PICKUP_REACH # Further with a Magnetic gem
const ENEMY_LAYER := 4

@export var can_shoot: bool = true
@export var can_melee: bool = true
@export var melee_primary: bool = false # Warrior sets true: LMB = Combo Melee, RMB = Shield Parry/Block

var is_dodging: bool = false
var is_dead: bool = false
var is_blocking: bool = false
var is_whirlwinding: bool = false
var dodge_timer: float = 0.0
var dodge_duration: float = 0.45
var dodge_direction: Vector2 = Vector2.ZERO
var shoot_cooldown_timer: float = 0.0
var melee_cooldown_timer: float = 0.0
var whirlwind_cooldown_timer: float = 0.0
var parry_window_timer: float = 0.0
var _parry_recovery: float = 0.0
var look_dir: Vector2 = Vector2.RIGHT # Guard direction
var facing: Vector2 = Vector2.RIGHT # Where his face points
var _regen_pause_timer: float = 0.0
var _heartbeat_timer: float = 0.0
var action_bar := ActionBar.new()
var empowered_strike_mult: float = 0.0
var frenzy_timer: float = 0.0
var undying_cooldown_timer: float = 0.0
var roll_cooldown_timer: float = 0.0
var _tackled: Array[EnemyBase] = [] # Run over by the tackle he is in
var slain_count: int = 0
var special_paid: float = 0.0 # What the last special move cost him
var moves: SpecialMoves = SpecialMoves.new()
var powers := Powers.new() # Of the talisman and the trinket he wears
var _calm: float = 0.0 # Seconds since he last hit or was hit
var _charge: float = 0.0 # Seconds a held shot has been drawn

# Visual Shockwave Ring FX state
var _ring_fx_radius: float = 0.0
var _ring_fx_max_radius: float = 48.0
var _ring_fx_alpha: float = 0.0
var _ring_fx_color: Color = Color(1.0, 0.82, 0.28)

var gold: int = 0
var _level_one: Dictionary = {} # Class stats at level 1; see apply_level_growth()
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
var _is_shooting: bool = false # Drawing a bow or casting; he can still walk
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
	moves.hero = self
	add_child(moves)
	powers.hero = self
	add_child(powers)
	action_bar.load_layout()
	inventory.inventory_changed.connect(recalculate_stats)
	talents.talents_changed.connect(recalculate_stats)
	talents.talents_reset.connect(inventory.stow_second_weapon)
	talents.sync_level(level)
	for field: String in ["base_max_hp", "initial_base_melee_damage", "initial_base_ranged_damage", "base_att", "base_def", "base_spd", "base_agility", "base_vit", "base_spirit"]:
		_level_one[field] = get(field)
	apply_level_growth()
	recalculate_stats()
	hp = max_hp
	fill_bar()
	add_to_group("player")
	if StatBus:
		StatBus.hp_changed.emit(hp, max_hp)
		StatBus.mp_changed.emit(mp, max_mp)
		StatBus.stats_updated.emit(att, def, spd, agility, vit, spirit)
		StatBus.gold_changed.emit(gold)
		StatBus.exp_changed.emit(exp, exp_required)
		StatBus.talent_points_changed.emit(talents.get_unspent_points())
	if WorldManager:
		WorldManager.update_grid.call_deferred(global_position)
	
	await get_tree().process_frame
	if is_inside_tree() and StatBus:
		StatBus.perks_updated.emit(perks)

func _draw():
	# Guard arc: shows exactly which directions the shield covers
	if is_blocking:
		var ward_col := Color(1.0, 0.86, 0.32, 0.9) if parry_window_timer > 0.0 else Color(0.38, 0.68, 1.0, 0.7)
		var half := deg_to_rad(block_arc) * 0.5
		var mid := look_dir.angle()
		var centre := Vector2(0, -2)
		var wedge := PackedVector2Array()
		for i in 17:
			wedge.append(centre + Vector2.from_angle(mid - half + half * 2.0 * i / 16.0) * 19.0)
		draw_polyline(wedge, ward_col, 2.0)
		if block_arc < 359.0:
			wedge.append(centre)
			draw_colored_polygon(wedge, Color(ward_col, 0.12))
		else: # All around him. Where it starts and ends it would touch itself, and such a shape is not drawn
			draw_circle(centre, 19.0, Color(ward_col, 0.12))

	# Frenzy
	if frenzy_timer > 0.0:
		draw_arc(Vector2(0, 4), 12.0, 0.0, TAU, 24, Color(0.95, 0.25, 0.18, 0.45), 1.4)

	# A shot being charged: a spark that grows where he aims, and flickers when it is ready
	if _charge > 0.1:
		var part := minf(1.0, _charge / CHARGE_TIME)
		var glow := bolt_color()
		var at := (look_dir * 13.0 + Vector2(0, 2)).round()
		var ready_now := part >= 1.0 and int(Time.get_ticks_msec() / 90.0) % 2 == 0
		draw_circle(at, 2.0 + part * (6.5 if talents.fx("charge") > 1.0 else 3.0), Color(glow, 0.45))
		draw_circle(at, 1.0 + part * (4.0 if talents.fx("charge") > 1.0 else 1.5), Color.WHITE if ready_now else glow)
		draw_arc(Vector2(0, 4), 15.0, -PI / 2.0, -PI / 2.0 + TAU * part, 24, Color(glow, 0.8), 1.5)

	# Expanding Shockwave Ring (Parry / Whirlwind / Crushing Roll / Undying)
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
	var needs_redraw := is_blocking or frenzy_timer > 0.0 or is_dodging or _charge > 0.0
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
		if parry_window_timer <= 0.0 and is_blocking and inventory.only_parries():
			_stop_blocking()
			_parry_recovery = PARRY_RECOVERY
	_parry_recovery = maxf(0.0, _parry_recovery - delta)
	if frenzy_timer > 0.0:
		frenzy_timer = max(0.0, frenzy_timer - delta)
	if undying_cooldown_timer > 0.0:
		undying_cooldown_timer = max(0.0, undying_cooldown_timer - delta)
	if whirlwind_cooldown_timer > 0.0:
		whirlwind_cooldown_timer = max(0.0, whirlwind_cooldown_timer - delta)
	if melee_cooldown_timer > 0.0:
		melee_cooldown_timer = max(0.0, melee_cooldown_timer - delta)

	roll_cooldown_timer = maxf(0.0, roll_cooldown_timer - delta)
	_regen_pause_timer = maxf(0.0, _regen_pause_timer - delta)
	_calm += delta
	_heartbeat_timer -= delta
	if hp < max_hp * 0.25 and _heartbeat_timer <= 0.0 and AudioManager:
		_heartbeat_timer = 0.9
		AudioManager.play("low_health")

	var old_mp = mp
	if Job.builds_up():
		if _calm > CALM_AFTER: # Rage and bloodlust fade once the fight is over
			mp = maxf(0.0, mp - FADE_RATE * delta)
	elif not is_blocking:
		if _regen_pause_timer <= 0.0:
			mp = min(max_mp, mp + stamina_per_second() * delta)
	else:
		# Gentle stamina drain while holding the shield up
		mp = maxf(0.0, mp - 8.0 * block_cost_mult * delta)
		if mp <= 0.5:
			_stop_blocking()

	if mp != old_mp and StatBus:
		StatBus.mp_changed.emit(mp, max_mp)
	
	# Regenerate HP (Vitality)
	var old_hp = hp
	if hp < max_hp and hp > 0:
		var hp_regen = vit * 0.15
		hp = min(max_hp, hp + hp_regen * delta)
		if hp != old_hp and StatBus:
			StatBus.hp_changed.emit(hp, max_hp)

const MAX_TEMPO := 1.75
const EASY_PACE := 140.0 # Speed beyond this counts for less ...
const EASY_SPIRIT := 20.0 # ... and so does spirit beyond this

## All numbers that follow from level, talents and a set of worn items. The inventory window
## uses it to show what an item would change before it is put on.
func compute_stats(worn: Array[ItemData]) -> Dictionary:
	var eq := inventory.get_equipment_stats(worn)
	var fx := func(key: String) -> float: return talents.fx(key) if talents else 0.0
	var weapon := _wielded(worn)
	var has_shield: bool = worn[6] != null and worn[6].type == ItemData.ItemType.OFFHAND and not weapon["two_handed"]
	var s := {}
	eq["att"] = roundi(Attributes.attack(eq))
	for stat: String in ["att", "def", "spd", "agility", "vit", "spirit"]:
		s[stat] = int(get("base_" + stat)) + int(eq[stat]) + int(fx.call(stat))

	s["max_hp"] = roundf((base_max_hp + float(eq["max_hp"]) + fx.call("flat_hp")) * (1.0 + fx.call("hp_pct") + Camp.health_bonus()))
	s["max_mp"] = roundf(base_max_mp + float(eq["max_mp"]) + fx.call("max_mp"))
	s["base_melee_damage"] = (initial_base_melee_damage + float(eq["base_melee_damage"])) * (1.0 + fx.call("damage") + ArmorWeight.power(worn))
	s["base_ranged_damage"] = initial_base_ranged_damage + float(eq["base_ranged_damage"])
	s["total_crit_chance"] = clampf(crit_chance + float(eq["crit_bonus"]) + fx.call("crit"), 0.0, 0.85)
	s["total_crit_damage"] = crit_damage + fx.call("crit_damage")
	# A one-handed weapon alone blocks worse than a shield; two hands full can only parry
	s["block_mitigation"] = 0.0 if weapon["two_handed"] or weapon.has("dual") else clampf((0.55 if has_shield else 0.40) + float(eq["block_bonus"]) + fx.call("block"), 0.35, 0.90)
	s["block_cost_mult"] = maxf(0.25, 1.0 - fx.call("block_cost"))
	s["block_arc"] = minf(360.0, BASE_BLOCK_ARC + fx.call("block_arc"))
	s["slash_reach_mult"] = 1.0 + fx.call("reach")
	# Agility grows with level and gear, so each point is worth less than the one before. It never gives more than 40%
	var skill := maxf(0.0, float(int(s["agility"]) - 10))
	s["atk_speed_mult"] = minf(MAX_TEMPO, 1.0 + 0.4 * skill / (skill + 120.0) + fx.call("tempo") + ArmorWeight.tempo(worn))
	s["healing_multiplier"] = 1.0 + fx.call("potions")
	s["mp_regen_mult"] = 1.0 + fx.call("regen")
	s["effective_dodge_cost"] = 0.0 if Job.builds_up() else maxf(10.0, float(Escape.of()["cost"]) - fx.call("roll_cost"))
	s["gold_mult"] = 1.0 + fx.call("gold")
	s["exp_mult"] = 1.0 + fx.call("exp")
	s["hit_damage"] = (float(s["base_melee_damage"]) + int(s["att"]) * Attributes.WORTH) * float(weapon["damage"])
	s["melee_cooldown"] = float(weapon["cooldown"]) / float(s["atk_speed_mult"])
	s["damage_per_second"] = float(s["hit_damage"]) / float(s["melee_cooldown"])
	# Costs and enemies' feet do not grow with the level, so here gear only counts against his level
	var soul: float = float(_level_one.get("base_spirit", base_spirit)) + fx.call("spirit") + _worth(eq["spirit"])
	s["spirit_worth"] = minf(soul, EASY_SPIRIT) + maxf(0.0, soul - EASY_SPIRIT) * 0.4
	var pace: float = 55.0 + (base_spd + fx.call("spd") + _worth(eq["spd"])) * 5.0
	s["move_speed"] = (minf(pace, EASY_PACE) + maxf(0.0, pace - EASY_PACE) * 0.3) * (1.0 + ArmorWeight.pace(worn))
	s["roll_wait"] = maxf(0.5, float(Escape.of()["wait"]) - fx.call("roll_cooldown") + ArmorWeight.roll_wait(worn))
	return s

## What points from gear are worth at his level: gear grows by 18% of its first value with each one.
func _worth(points: float) -> float:
	return points / (1.0 + 0.18 * (level - 1))

## How he handles what he holds: the kind of his weapon, or two at once (Wrath and Fury).
func _wielded(worn: Array[ItemData] = inventory.equipment) -> Dictionary:
	var weapon := WeaponClass.of(worn[0])
	if not inventory.is_dual(worn):
		return weapon
	weapon = weapon.duplicate()
	weapon["dual"] = true
	weapon["swing"] = float(weapon["swing"]) / DUAL_TEMPO
	weapon["cooldown"] = float(weapon["cooldown"]) / DUAL_TEMPO
	weapon["damage"] = float(weapon["damage"]) * DUAL_DAMAGE
	return weapon

## --- The bar: stamina fills up by itself, rage and bloodlust build up by fighting ---

func stamina_per_second() -> float:
	return (2.0 + spirit_worth * 0.275) * mp_regen_mult

## Rested and ready: full stamina, but no rage yet.
func fill_bar() -> void:
	mp = 0.0 if Job.builds_up() else max_mp

func add_to_bar(amount: float) -> void:
	mp = clampf(mp + amount, 0.0, max_mp)
	StatBus.mp_changed.emit(mp, max_mp)

func _build_bar(amount: float) -> void:
	_calm = 0.0
	if Job.builds_up():
		add_to_bar(amount * (1.0 + talents.fx("bar_gain") + maxf(0.0, spirit_worth - 10.0) * 0.02))

func special_cost() -> float:
	if powers.next_special_is_free():
		return 0.0
	return float(Job.of(Job.now()).get("special_cost", 26.0)) * maxf(0.3, 1.0 - talents.fx("special_cost"))

func can_roll() -> bool:
	return has_dodge_ability and (debug_invulnerable or (roll_cooldown_timer <= 0.0 and mp >= effective_dodge_cost))

## Enemies have lost sight of him.
func is_hidden() -> bool:
	return is_dodging and Escape.id() == "vanish"

func _frenzy() -> float:
	return 1.25 if frenzy_timer > 0.0 else 1.0

func foes_near(at: Vector2, radius: float) -> Array[EnemyBase]:
	var near: Array[EnemyBase] = []
	for foe: Node in get_tree().get_nodes_in_group("enemies"):
		if foe is EnemyBase and not foe.is_dead and foe.global_position.distance_to(at) <= radius:
			near.append(foe)
	return near

func nearest_foe(at: Vector2, radius: float) -> EnemyBase:
	var best: EnemyBase = null
	for foe in foes_near(at, radius):
		if best == null or foe.global_position.distance_squared_to(at) < best.global_position.distance_squared_to(at):
			best = foe
	return best

## The colour of his magic: that of the specialization he has put most points into.
func bolt_color() -> Color:
	var tab := talents.main_tab()
	var own: Color = Job.of(Job.now()).get("bolt", Color(1.0, 0.88, 0.45))
	return TalentBook.tabs(Job.now())[tab].get("bolt", own) if tab >= 0 else own

func recalculate_stats():
	var s := compute_stats(inventory.equipment)
	for key: String in s:
		set(key, s[key])
	powers.refresh(inventory.equipment)

	hp = min(hp, max_hp)
	mp = min(mp, max_mp)
	
	if StatBus:
		StatBus.stats_updated.emit(att, def, spd, agility, vit, spirit)
		StatBus.hp_changed.emit(hp, max_hp)
		StatBus.mp_changed.emit(mp, max_mp)

func take_damage(amount: float, source_pos: Vector2 = Vector2.ZERO, should_knockback: bool = true, attacker: Node = null):
	if is_dead or debug_invulnerable or iframe_timer > 0 or is_dodging: return

	# The shield only covers the side the hero is looking at
	var guarded := is_guarding_against(source_pos)
	var warded := moves.ward_time > 0.0
	_calm = 0.0

	# 1. TIMED SWORD / SHIELD PARRY CHECK!
	if guarded and parry_window_timer > 0.0:
		_trigger_parry_success(source_pos, attacker)
		return

	if randf() < talents.fx("evade"):
		iframe_timer = 0.3
		StatBus.spawn_text.emit(global_position + Vector2(0, -10), "MISSED", Color(0.7, 0.75, 1.0), false)
		return

	var incoming := amount
	# 2. Active Shield Block mitigation
	if guarded or warded:
		incoming *= 1.0 - (maxf(0.5, block_mitigation) if warded else block_mitigation)
		if AudioManager:
			AudioManager.play("block")
		if StatBus:
			StatBus.spawn_text.emit(global_position + Vector2(0, -10), "BLOCKED", Color(0.45, 0.75, 1.0), false)

	# 3. Talents that take off a share
	incoming *= 1.0 - talents.fx("tough")
	if hp <= max_hp * 0.5:
		incoming *= 1.0 - talents.fx("tough_low")

	# Armor takes off a share, never everything, so it stays useful without making anyone immune
	var final_damage = max(1.0, incoming * _armor_factor())

	# 4. Whoever hits him is hurt as well
	var thorns := talents.fx("thorns")
	if thorns > 0.0:
		_apply_retaliation(source_pos, (12.0 + float(def) * 0.50) * thorns, attacker)

	# 5. Refuses to die, once a minute
	if hp - final_damage <= 0.0 and talents.fx("undying") > 0.0 and undying_cooldown_timer <= 0.0:
		undying_cooldown_timer = 60.0
		hp = max(1.0, max_hp * 0.35)
		iframe_timer = 2.0
		trigger_ring_fx(64.0, Color(1.0, 0.55, 0.15))
		_deal_aoe_damage(global_position, 60.0, base_melee_damage * 1.5, 220.0)
		apply_screenshake(7.0, 0.3)
		if StatBus:
			StatBus.hp_changed.emit(hp, max_hp)
			StatBus.spawn_text.emit(global_position, "TOO ANGRY TO DIE!", Color.GOLD, true)
		return

	if hp - final_damage <= 0.0 and powers.cheat_death():
		return

	hp = max(0.0, hp - final_damage)
	if Job.bar_name() == "Rage":
		_build_bar(final_damage / max_hp * PAIN_RATE * (1.0 + talents.fx("pain_gain")))
	iframe_timer = iframe_duration * (0.45 if guarded else 1.0)
	
	if should_knockback and not guarded and source_pos != Vector2.ZERO:
		var dir = (global_position - source_pos).normalized()
		apply_knockback(dir, 185.0)
		
	apply_screenshake(3.5, 0.18)
	if StatBus:
		StatBus.hp_changed.emit(hp, max_hp)
		StatBus.spawn_text.emit(global_position, str(int(round(final_damage))), Color(1.0, 0.30, 0.30), false)
	
	if hp <= 0.0:
		_die()
		return
	powers.on_hurt()
	
	if AudioManager and not guarded:
		AudioManager.play("hurt")
	if avatar:
		avatar.flash_hit()
	if sprite and sprite.visible:
		var tween = create_tween()
		tween.tween_property(sprite, "modulate", Color(6, 6, 6, 1), 0.05)
		tween.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.06)

func _armor_factor() -> float:
	var k := 40.0 + 10.0 * level
	return k / (k + maxf(0.0, float(def)))

func is_guarding_against(source_pos: Vector2) -> bool:
	if not is_blocking or source_pos == Vector2.ZERO:
		return false
	var to_source := source_pos - global_position
	return to_source == Vector2.ZERO or absf(look_dir.angle_to(to_source)) <= deg_to_rad(block_arc) * 0.5 + 0.001

func _trigger_parry_success(source_pos: Vector2, _attacker: Node = null) -> void:
	parry_window_timer = 0.0
	iframe_timer = 0.35
	restore_stamina(12.0)
	if inventory.only_parries():
		_stop_blocking() # Free to answer at once
	apply_screenshake(5.5, 0.18)
	trigger_ring_fx(54.0, Color(1.0, 0.88, 0.30))
	if avatar:
		avatar.play_parry_burst()
	if AudioManager:
		AudioManager.play("parry")
	if StatBus:
		StatBus.spawn_text.emit(global_position + Vector2(0, -14), "PARRY!", Color.GOLD, true)

	_deal_aoe_damage(global_position, 52.0, base_melee_damage * (0.65 + talents.fx("parry_wave")), 220.0)
	empowered_strike_mult = talents.fx("parry_empower")

	if talents.fx("aegis") > 0.0:
		iframe_timer = 1.0
		moves.sweep_shots(72.0)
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

## Hurts everything around a place. `times`: multiplies the whole hit, his attack included.
func _deal_aoe_damage(center: Vector2, radius: float, raw_base_dmg: float, kb_force: float, times: float = 1.0, spared: Node = null) -> int:
	var hits := 0
	var targets = get_tree().get_nodes_in_group("enemies")
	targets.append_array(get_tree().get_nodes_in_group("destructible"))
	for body in targets:
		if not is_instance_valid(body) or body == spared or ("is_dead" in body and body.is_dead):
			continue
		if body.global_position.distance_to(center) <= radius:
			if body.has_method("take_damage"):
				_hurt(body, get_damage_data(raw_base_dmg, body, 0.1, times))
				hits += 1
			if kb_force != 0.0 and body.has_method("knockback"):
				var kb_dir = (body.global_position - center).normalized()
				if kb_dir == Vector2.ZERO: kb_dir = Vector2.RIGHT
				body.knockback(kb_dir, kb_force)
	return hits

## One hit on one foe, `times` as hard as a plain one.
func strike(foe: Node2D, times: float, always_crit := false) -> void:
	_hurt(foe, get_damage_data(base_melee_damage, foe, 0.1, times, always_crit))

## Every hit he deals ends here: damage, numbers, and what his talents add to it.
func _hurt(body: Node2D, hit: Dictionary) -> void:
	if not body.has_method("take_damage"):
		return
	var was_alive: bool = "is_dead" in body and not body.is_dead
	var foe := body as EnemyBase
	StatBus.spawn_text.emit(body.global_position, hit.text, hit.color, hit.is_crit)
	if not body.is_in_group("destructible"):
		StatBus.spawn_blood.emit(body.global_position, int(hit.damage))
	if foe and was_alive:
		_calm = 0.0
		var share := talents.fx("dot")
		if share > 0.0:
			foe.bleed(hit.damage * share, {"Necromancer": Color(0.6, 1.0, 0.35), "Sorceress": Color(1.0, 0.6, 0.25)}.get(Job.now(), Color(0.95, 0.3, 0.3)))
		if talents.fx("chill") > 0.0:
			foe.chill(talents.fx("chill"), 2.0)
		if randf() < talents.fx("hold_chance"):
			foe.hold(0.8, "ice")
		if talents.fx("lifesteal") > 0.0:
			mend(hit.damage * talents.fx("lifesteal"))
		if hit.is_crit and talents.fx("crit_bar") > 0.0:
			add_to_bar(talents.fx("crit_bar"))
	body.take_damage(powers.finish_off(foe, hit.damage) if foe and was_alive else hit.damage)
	if foe and was_alive:
		powers.after_hit(foe)
	if was_alive and body.is_dead:
		foe_slain.emit(body.global_position, hit.is_crit)
		_on_enemy_slain(body.global_position)

## Part of a hit leaps from the foe it struck to the next one.
func _chain(from: Node2D, hit: Dictionary) -> void:
	var share := talents.fx("chain")
	if share <= 0.0:
		return
	var next: EnemyBase = null
	for foe in foes_near(from.global_position, 80.0):
		if foe != from and (next == null or foe.global_position.distance_to(from.global_position) < next.global_position.distance_to(from.global_position)):
			next = foe
	if next:
		LightningArc.spawn(get_parent(), from.global_position, next.global_position, bolt_color())
		var damage: float = hit.damage * share
		_hurt(next, {"damage": damage, "is_crit": false, "color": bolt_color(), "text": str(int(round(damage)))})

func _on_enemy_slain(at: Vector2) -> void:
	slain_count += 1
	if talents.fx("kill_heal") > 0.0:
		heal(max_hp * talents.fx("kill_heal"))
	frenzy_timer = maxf(frenzy_timer, talents.fx("kill_tempo"))
	if talents.fx("kill_bar") > 0.0:
		add_to_bar(talents.fx("kill_bar"))
	if talents.fx("kill_burst") > 0.0:
		_burst.call_deferred(at, talents.fx("kill_burst"))

func _burst(at: Vector2, times: float) -> void:
	if is_dead:
		return
	SplashRing.spawn(get_parent(), at, 42.0, bolt_color())
	_deal_aoe_damage(at, 42.0, base_melee_damage, 60.0, times)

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
	# Whatever struck him is still at it. The world may only go once it has finished.
	StatBus.session_fail.emit.call_deferred()
	queue_free()

func heal(amount: float):
	var final_amount = amount * healing_multiplier
	hp = min(max_hp, hp + final_amount)
	if StatBus:
		StatBus.hp_changed.emit(hp, max_hp)
		StatBus.spawn_text.emit(global_position, "+" + str(int(round(final_amount))), Color(0.32, 0.95, 0.45), false)

## Heals without a number, for what comes in drops.
func mend(amount: float) -> void:
	hp = minf(max_hp, hp + amount)
	StatBus.hp_changed.emit(hp, max_hp)

func restore_stamina(amount: float):
	var final_amount = amount * healing_multiplier
	mp = min(max_mp, mp + final_amount)
	if StatBus:
		StatBus.mp_changed.emit(mp, max_mp)
		StatBus.spawn_text.emit(global_position, "+" + str(int(round(final_amount))) + " " + Job.bar_name(), Job.bar_color().lightened(0.35), false)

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
	apply_level_growth()
	if talents:
		talents.sync_level(level)
	recalculate_stats()
	hp = max_hp
	if not Job.builds_up():
		mp = max_mp
	trigger_ring_fx(56.0, Color.GOLD)
	if AudioManager:
		AudioManager.play("level_up")

	if StatBus:
		StatBus.hp_changed.emit(hp, max_hp)
		StatBus.mp_changed.emit(mp, max_mp)
		StatBus.leveled_up.emit(level)
		StatBus.spawn_text.emit(global_position, "LEVEL UP! Lv." + str(level) + (" (+1 Talent Pt)" if TalentComponent.points_for_level(level) > TalentComponent.points_for_level(level - 1) else ""), Color.GOLD, true)

## Base stats are always worked out from the level, so saves follow any change to these numbers.
func apply_level_growth() -> void:
	var ups := level - 1
	exp_required = floor(100.0 * pow(level, 1.35))
	base_max_hp = _level_one["base_max_hp"] * (1.0 + 0.12 * ups)
	initial_base_melee_damage = _level_one["initial_base_melee_damage"] * (1.0 + 0.18 * ups)
	initial_base_ranged_damage = _level_one["initial_base_ranged_damage"] * (1.0 + 0.18 * ups)
	base_att = _level_one["base_att"] + 2 * ups
	base_def = _level_one["base_def"] + ups
	base_spd = _level_one["base_spd"] + ups / 2
	base_agility = _level_one["base_agility"] + ups
	base_vit = _level_one["base_vit"] + 2 * ups
	base_spirit = _level_one["base_spirit"] + ups

func debug_change_level(delta: int):
	if delta > 0:
		level_up()
	else:
		if level <= 1: return
		level -= 1
		apply_level_growth()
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
	add_gold(final_gold)
	powers.on_coin()
	if AudioManager:
		AudioManager.play("coin")

## Exact amount, without the Spoils of War bonus. Negative to spend.
func add_gold(amount: int) -> void:
	gold += amount
	if StatBus:
		StatBus.gold_changed.emit(gold)

func get_damage_data(base_val: float, target: Node = null, variance: float = 0.1, mult: float = 1.0, always_crit: bool = false) -> Dictionary:
	var scaled_base_val = (base_val + att * Attributes.WORTH) * mult
	var base = scaled_base_val * randf_range(1.0 - variance, 1.0 + variance)

	# Empowered strike from Shield Slam parry
	if empowered_strike_mult > 0.0:
		base *= (1.0 + empowered_strike_mult)
		empowered_strike_mult = 0.0

	base *= _situation(target)
	var is_crit = always_crit or randf() < total_crit_chance
	var final = base * (total_crit_damage if is_crit else 1.0)
	final = max(1.0, final)
	
	return {
		"damage": final,
		"is_crit": is_crit,
		"color": Color(1.0, 0.78, 0.20) if is_crit else Color.WHITE,
		"text": str(int(round(final))) + ("!" if is_crit else "")
	}

## What the moment adds to a hit: his state, the foe's, and the distance between them.
func _situation(target: Node) -> float:
	var bonus := 1.0 + talents.fx("low_fury") * (1.0 - clampf(hp / maxf(1.0, max_hp), 0.0, 1.0))
	if moves.banner_time > 0.0:
		bonus += SpecialMoves.BANNER_BONUS
	var foe := target as EnemyBase
	if foe:
		var left: float = foe.hp / maxf(1.0, foe.max_hp)
		if left < 0.40:
			bonus += talents.fx("execute")
		elif left > 0.80:
			bonus += talents.fx("first_strike")
		if foe.global_position.distance_to(global_position) > 110.0:
			bonus += talents.fx("far")
		if foe.is_weakened():
			bonus += talents.fx("vs_weak")
		if foe.brittle:
			bonus += 0.25
		bonus *= foe.frailty()
	return bonus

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

	action_bar.poll()
	if not TouchControls.on and Input.is_action_just_pressed("shoot") and not action_bar.pointer_on_ui and click_world(get_global_mouse_position()):
		action_bar.swallow_click()

	var tempo_mult = atk_speed_mult * _frenzy()

	# Attack: Melee Combo for Warrior, Ranged Knife for Knight
	if melee_primary:
		if talents.fx("charge") > 0.0 and WeaponClass.of(inventory.equipment[0]).has("ranged"):
			_draw_shot(delta * tempo_mult)
		elif can_melee and action_bar.is_held("attack") and not is_swinging and not is_whirlwinding and not is_blocking and not is_dodging and melee_cooldown_timer <= 0.0:
			if WeaponClass.of(inventory.equipment[0]).has("ranged"):
				_loose()
			else:
				_swing_sword(0.0) # Primary melee combo costs 0 Stamina!
			melee_cooldown_timer = melee_cooldown * atk_speed_mult / tempo_mult
	else:
		if can_shoot and action_bar.is_held("attack") and shoot_cooldown_timer <= 0.0:
			_shoot()
			shoot_cooldown_timer = max(0.05, (0.28 * (10.0 / float(max(1, agility)))) / tempo_mult)

	# Block: Shield Parry/Block for Warrior, Heavy Sword Sweep for Knight
	if melee_primary:
		if can_melee:
			if action_bar.just_pressed("block") and Job.can_guard() and (mp >= 5.0 or Job.builds_up()) and not is_dodging and not is_whirlwinding and _parry_recovery <= 0.0:
				_start_blocking()
			elif is_blocking and not action_bar.is_held("block") and not inventory.only_parries():
				_stop_blocking()
	else:
		if can_melee and action_bar.just_pressed("block") and (mp >= 25.0 or debug_invulnerable) and not is_swinging:
			_swing_sword(25.0)
		
	if action_bar.just_pressed("whirlwind"):
		perform_whirlwind()
	if action_bar.just_pressed("health"):
		drink_potion(true)
	if action_bar.just_pressed("stamina"):
		drink_potion(false)

	var move_mult = speed_scale * _frenzy() * (0.55 if _is_shooting or _charge > 0.0 else 1.0)
	var current_move_speed = move_speed * move_mult
	var current_dodge_speed = (73.0 + move_speed * 1.4) * speed_scale

	var input_dir := TouchControls.move if TouchControls.move != Vector2.ZERO else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if is_dodging:
		dodge_timer -= delta
		var escape := Escape.of()
		if escape.has("burst"): # Fast out of the crouch, slowing as he comes back up
			velocity = dodge_direction * current_dodge_speed * lerpf(escape["burst"][1], escape["burst"][0], clampf(dodge_timer / dodge_duration, 0.0, 1.0))
		elif escape.has("steer"):
			velocity = input_dir.normalized() * current_move_speed * float(escape["steer"])
			_face(velocity)
			if avatar:
				avatar.set_anim_state("walk" if velocity != Vector2.ZERO else "idle")
			if action_bar.just_pressed("roll") and dodge_duration - dodge_timer > 0.25: # He has seen enough
				dodge_timer = 0.0
				iframe_timer = minf(iframe_timer, 0.25)
				roll_cooldown_timer = roll_wait
		else:
			velocity = Vector2.ZERO
		if Escape.id() == "tackle":
			_run_over()
		if dodge_timer <= 0.0:
			is_dodging = false
			_on_dodge_landed()
	else:
		if is_blocking or (melee_primary and is_swinging and not _is_shooting):
			velocity = Vector2.ZERO
			if is_blocking:
				_look_at_mouse()
			_update_movement_animation()
			if not is_blocking and action_bar.just_pressed("roll") and can_roll():
				_dodge_toward(input_dir)
		else:
			velocity = input_dir.normalized() * current_move_speed
			
			_update_movement_animation()
				
			if not action_bar.is_held("attack") and not (action_bar.is_held("block") and Job.can_guard()):
				if velocity != Vector2.ZERO:
					_face(velocity)

			if action_bar.just_pressed("roll") and can_roll():
				_dodge_toward(input_dir)
			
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
		modulate.a = 0.55 if Engine.get_frames_drawn() % 4 < 2 and not (is_dodging and Escape.of().has("steer")) else 1.0
	else:
		modulate.a = 1.0
		_check_enemy_contact()

## What he aims at: the mouse, or what the fingers choose.
func aim_point() -> Vector2:
	return global_position + TouchControls.aim_from(self) if TouchControls.on else get_global_mouse_position()

func _face(dir: Vector2) -> void:
	if dir != Vector2.ZERO:
		facing = dir.normalized()
	if avatar:
		avatar.face(dir.normalized())
	if sprite and absf(dir.x) > 0.1:
		sprite.flip_h = dir.x < 0.0

func _look_at_mouse() -> void:
	var to_mouse := aim_point() - global_position
	if to_mouse.length() > 2.0:
		look_dir = to_mouse.normalized()
		_face(look_dir)

## From anywhere in the bag, with one key.
func drink_potion(is_health: bool) -> void:
	if not inventory.use_first_consumable(is_health, self):
		StatBus.spawn_text.emit(global_position, "No health potions left" if is_health else "No stamina potions left", Color(1.0, 0.45, 0.45) if is_health else Color.SKY_BLUE, false)

## A click on an item within reach, or on something he can use (group "prompts"). True when the click was spent.
## `slack`: how far beside an item it still counts.
func click_world(at: Vector2, slack: float = 0.0) -> bool:
	if not TouchControls.on and get_viewport().gui_get_hovered_control() is Button:
		return false
	for spot: Node2D in get_tree().get_nodes_in_group("prompts"):
		if spot.call("is_clickable_at", at):
			spot.call("use")
			return true
	var best: DroppedItem = null
	for drop: DroppedItem in get_tree().get_nodes_in_group("pickups"):
		if drop.is_clickable_at(at, slack) and drop.is_in_reach_of(self):
			if best == null or drop.global_position.distance_to(at) < best.global_position.distance_to(at):
				best = drop
	if best == null:
		return false
	best.pick_up(self)
	return true

func _update_movement_animation() -> void:
	if is_dodging:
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
	parry_window_timer = TWO_HAND_PARRY if inventory.only_parries() else SHIELD_PARRY
	_look_at_mouse()
	if AudioManager:
		AudioManager.play("guard")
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

## A roll goes where he walks, or else where he looks. A leap always goes back from where he aims.
func _dodge_toward(walking: Vector2) -> void:
	var aim := (aim_point() - global_position).normalized()
	if Escape.of().get("back", false):
		_perform_dodge(-aim if aim != Vector2.ZERO else -facing)
	elif walking != Vector2.ZERO:
		_perform_dodge(walking)
	else:
		_perform_dodge(facing if TouchControls.on or aim == Vector2.ZERO else aim)

func _perform_dodge(direction: Vector2):
	_stop_blocking()
	if not debug_invulnerable:
		mp = max(0.0, mp - effective_dodge_cost)
		if StatBus:
			StatBus.mp_changed.emit(mp, max_mp)
	var escape := Escape.of()
	powers.on_escape(global_position)
	is_dodging = true
	dodge_duration = escape["time"]
	dodge_timer = dodge_duration
	roll_cooldown_timer = dodge_duration + roll_wait
	dodge_direction = direction.normalized()
	iframe_timer = maxf(iframe_timer, escape["safe"])
	_regen_pause_timer = ROLL_REGEN_PAUSE
	collision_mask &= ~ENEMY_LAYER # Through enemies, not into them
	_tackled.clear()
	if not escape.has("steer"):
		_face(-dodge_direction if escape.get("back", false) else dodge_direction) # A leap keeps its eyes on the enemy
	AudioManager.play(escape["sound"])
	if avatar:
		if not (_charge > 0.0 and escape.get("aims", false)): # A drawn bow stays drawn
			avatar.stop_shot()
		avatar.play_escape(Escape.id(), dodge_duration)
	if escape.has("jump"):
		_jump(dodge_direction * float(escape["jump"]))
	if sprite and sprite.visible and sprite.sprite_frames and sprite.sprite_frames.has_animation("leap"):
		sprite.play("leap")

## There at once, unless a wall is in the way. The camera follows a little slower.
func _jump(way: Vector2) -> void:
	var from := global_position
	for i in 8:
		if move_and_collide(way / 8.0):
			break
		if avatar and i % 2 == 0:
			avatar.leave_ghost(bolt_color())
	if avatar:
		avatar.play_flash_of_light(bolt_color())
	if camera:
		camera.offset = from - global_position
		create_tween().tween_property(camera, "offset", Vector2.ZERO, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## Everyone a tackle runs into is shoved aside, once. Only a talent makes it hurt. A boss stops him dead.
func _run_over() -> void:
	for foe in foes_near(global_position, 40.0):
		if global_position.distance_to(foe.global_position) > (40.0 if foe.is_in_group("bosses") else 26.0) or foe in _tackled:
			continue
		_tackled.append(foe)
		var aside := (foe.global_position - global_position).normalized()
		var power := talents.fx("roll_slam")
		foe.knockback(dodge_direction + aside, 230.0, 0.3)
		if avatar:
			avatar.play_hit_impact(foe.global_position, power > 0.0)
		AudioManager.play("hit_heavy")
		apply_screenshake(4.0 if power > 0.0 else 2.0, 0.1)
		if power > 0.0:
			strike(foe, power)
		if foe.is_in_group("bosses"):
			dodge_timer = 0.0
			roll_cooldown_timer = roll_wait

func _on_dodge_landed() -> void:
	collision_mask |= ENEMY_LAYER
	if avatar:
		avatar.end_escape()
		avatar.set_anim_state("idle")
	frenzy_timer = maxf(frenzy_timer, talents.fx("roll_tempo"))
	if talents.fx("roll_slam") > 0.0 and Escape.id() == "roll":
		trigger_ring_fx(46.0, Color(0.95, 0.72, 0.25))
		_deal_aoe_damage(global_position, 46.0, base_melee_damage, 180.0, talents.fx("roll_slam"))
		if AudioManager:
			AudioManager.play("slam")
		apply_screenshake(4.0, 0.14)

## The special move of his job (SpecialMoves).
func perform_whirlwind() -> void:
	if not can_melee or is_whirlwinding or is_dodging or whirlwind_cooldown_timer > 0.0:
		return
	var cost := special_cost()
	if not debug_invulnerable and mp < cost:
		if StatBus:
			StatBus.spawn_text.emit(global_position, "Need %s!" % Job.bar_name(), Job.bar_color().lightened(0.35), false)
		return

	_stop_blocking()
	if not debug_invulnerable:
		add_to_bar(-cost)
	special_paid = cost
	powers.on_special()
	is_whirlwinding = true
	whirlwind_cooldown_timer = 1.4
	await moves.perform(Job.of(Job.now())["special"]["id"], 1.0 + talents.fx("special_power"), 1.0 + talents.fx("special_size"))
	is_whirlwinding = false

func _check_enemy_contact():
	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()
		if collider and collider.is_in_group("enemies"):
			var kb_dir = (global_position - collider.global_position).normalized()
			if not is_guarding_against(collider.global_position):
				apply_knockback(kb_dir, 185.0)
			if collider.has_method("knockback"):
				collider.knockback(-kb_dir, 110.0)
				
			if not debug_invulnerable and iframe_timer <= 0:
				var e_mult = float(collider.get("damage_multiplier")) if "damage_multiplier" in collider else 1.0
				var dmg = randf_range(14.0, 20.0) * e_mult
				take_damage(dmg, collider.global_position, false, collider)
			break

func apply_knockback(dir: Vector2, force: float):
	knockback_velocity = dir * force
	knockback_timer = 0.14

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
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

## Wind-up, blow, follow-through. Only the blow hurts; rolling or guarding breaks off the swing at any point.
func _swing_sword(stamina_cost: float = 0.0):
	is_swinging = true
	if stamina_cost > 0.0 and not debug_invulnerable:
		mp = max(0.0, mp - stamina_cost)
		if StatBus:
			StatBus.mp_changed.emit(mp, max_mp)

	var weapon := _wielded()
	var tempo := atk_speed_mult * _frenzy()
	var swing_dur := float(weapon["swing"]) / tempo
	var strike_start := swing_dur * float(weapon["windup"])
	var strike_end := swing_dur * float(weapon["strike"])
	var reach := slash_reach_mult * float(weapon["reach"])
	var whoosh: String = weapon["sound"]

	var to_mouse: Vector2 = aim_point() - global_position
	var aim := to_mouse.angle()
	_face(to_mouse)
	_combo_step = (_combo_step + 1) % 3
	_play_melee_combo_sprite_anim(_combo_step)
	_swing_direction *= -1
	if avatar:
		avatar.play_swing(_combo_step, atan2(to_mouse.y, maxf(0.001, absf(to_mouse.x))), swing_dur)

	var from_angle: float = aim - (PI / 1.9 * _swing_direction)
	var to_angle: float = aim + (PI / 1.9 * _swing_direction)
	sword_pivot.rotation = from_angle
	sword_area.position.x = 22.0 * reach
	sword_area.scale = Vector2(reach, float(_swing_direction) * reach)
	sword_area.monitoring = true
	# The Knight still uses the old sword art; the WarriorAvatar draws its own weapon and trail
	slash_vfx.color = Color(1.0, 0.88, 0.42, 0.85) if empowered_strike_mult > 0.0 else Color(1.0, 0.96, 0.82, 0.72)
	slash_vfx.scale = Vector2.ONE * 1.4
	sword_sprite.visible = not melee_primary and avatar == null

	var finisher := _combo_step == 2 # Every third hit is 22% harder
	var hit_bodies: Array = []
	var struck := false
	var landed := false
	var timer := 0.0
	while timer < swing_dur:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if is_dead or is_dodging or is_blocking: # Guard and attack never overlap
			break
		# A long frame must not skip the blow: physics needs a few steps to notice what it touches
		timer += minf(get_process_delta_time(), 1.0 / 30.0)
		if timer < strike_start:
			continue
		if not struck:
			struck = true
			slash_vfx.visible = avatar == null
			AudioManager.play(whoosh)
		sword_pivot.rotation = lerpf(from_angle, to_angle, clampf((timer - strike_start) / (strike_end - strike_start), 0.0, 1.0))
		# A few frames of grace after the blow, so quick swings cannot slip between physics steps
		if timer <= strike_end + 0.035:
			for body in sword_area.get_overlapping_bodies():
				if (body.is_in_group("enemies") or body.is_in_group("destructible")) and not hit_bodies.has(body):
					if hit_bodies.is_empty():
						_kick_camera(aim, float(weapon["shake"]) * (1.35 if finisher else 1.0))
					hit_bodies.append(body)
					_land_hit(body, weapon, finisher, 1.0 if hit_bodies.size() == 1 else 0.25)
		if timer >= strike_end and not landed:
			landed = true
			if powers.echoes():
				powers.strike_again(hit_bodies.duplicate(), weapon, finisher, aim, reach)
			slash_vfx.visible = false
			if WeaponClass.kind_of(inventory.equipment[0]) == "hammer":
				# The head comes down whether or not somebody is under it
				AudioManager.play("slam", 0.0 if finisher else -5.0)
				if avatar:
					avatar.play_ground_slam(finisher)
				if hit_bodies.is_empty():
					_kick_camera(PI / 2.0, 2.5)

	sword_area.monitoring = false
	slash_vfx.visible = false
	sword_sprite.visible = false
	is_swinging = false

## One shot with a bow or staff, or a thrown dagger: draw, let go, recover. Every third one hits harder, like a combo.
## `charge`: how far a held shot was drawn, from 0 to 1.
func _loose(charge: float = 0.0) -> void:
	is_swinging = true
	_is_shooting = true
	var weapon := WeaponClass.of(inventory.equipment[0])
	var swing_dur := float(weapon["swing"]) / (atk_speed_mult * _frenzy())
	_combo_step = (_combo_step + 1) % 3
	var release := swing_dur * float(weapon["windup"])
	if charge > 0.0: # Already drawn
		release = 0.02
		weapon = weapon.duplicate(true)
		weapon["charge"] = charge
		if talents.fx("charge") > 1.0:
			weapon["damage"] *= lerpf(1.0, 1.6, charge)
			weapon["ranged"]["pierce"] = -int(talents.fx("pierce")) # It bursts on the first one it meets
		else:
			weapon["damage"] *= lerpf(1.0, 4.8, charge)
			weapon["ranged"]["pierce"] = 99 if charge >= 1.0 else 1
			weapon["ranged"]["speed"] *= lerpf(1.0, 1.5, charge)
	var timer := 0.0
	var sent := false
	if avatar:
		avatar.play_shot(swing_dur, release / swing_dur)
	while timer < swing_dur:
		var aim := aim_point() - global_position
		if not sent:
			_face(aim)
			if avatar:
				avatar.aim_at(aim)
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if is_dead or (is_dodging and not Escape.of().has("jump")) or is_blocking:
			break
		timer += minf(get_process_delta_time(), 1.0 / 30.0)
		if timer >= release and not sent:
			sent = true
			AudioManager.play("bow_heavy" if charge > 0.6 and weapon["sound"] == "bow" else weapon["sound"])
			var aside := aim.normalized().orthogonal() * 4.0
			if powers.echoes(): # Two, side by side
				_send_shot(aim, weapon, _combo_step == 2 and charge == 0.0, global_position + aside)
				_send_shot(aim, weapon, _combo_step == 2 and charge == 0.0, global_position - aside)
			else:
				_send_shot(aim, weapon, _combo_step == 2 and charge == 0.0)
			if charge == 0.0 and randf() < talents.fx("twin"):
				var second := weapon.duplicate()
				second["damage"] = float(weapon["damage"]) * 0.5
				_send_shot(aim.rotated(deg_to_rad(8.0 if randf() < 0.5 else -8.0)), second)
			_kick_camera(aim.angle() + PI, 1.2 + 4.0 * charge)
	_is_shooting = false
	is_swinging = false

## Holding the attack draws the shot, letting go looses it (Heartseeker, Great Fireball). A short press is a normal shot.
func _draw_shot(delta: float) -> void:
	if is_dodging and Escape.of().get("aims", false): # Kept as it is until he lands
		return
	if not can_melee or is_swinging or is_whirlwinding or is_blocking or is_dodging:
		if _charge > 0.0:
			_charge = 0.0
			queue_redraw()
			if avatar and not is_swinging:
				avatar.stop_shot()
		return
	if action_bar.is_held("attack") and (_charge > 0.0 or melee_cooldown_timer <= 0.0):
		if _charge == 0.0 and avatar:
			avatar.play_shot(3600.0, 1.0)
		var before := _charge
		_charge += delta
		_look_at_mouse()
		if avatar:
			avatar.aim_at(look_dir)
		if before < CHARGE_TIME and _charge >= CHARGE_TIME:
			AudioManager.play("charge")
	elif _charge > 0.0:
		var part := minf(1.0, _charge / CHARGE_TIME)
		_charge = 0.0
		queue_redraw()
		_loose(part if part > 0.2 else 0.0)
		melee_cooldown_timer = melee_cooldown * (0.6 if part > 0.2 else 1.0) / _frenzy()

func _send_shot(dir: Vector2, weapon: Dictionary, finisher: bool = false, from: Vector2 = Vector2.INF) -> BulletManager.Bullet:
	var shot: Dictionary = weapon["ranged"]
	dir = dir.normalized() if dir.length() > 0.5 else look_dir
	if from == Vector2.INF:
		from = global_position
	var struck := [0]
	var flying := BulletManager.spawn_shot(from + dir * 9.0 + Vector2(0, 2), dir, float(shot["speed"]), float(shot["range"]) * slash_reach_mult, int(shot["pierce"]) + int(talents.fx("pierce")),
		func(body: Node2D) -> void:
			if is_instance_valid(self) and not is_dead:
				struck[0] += 1
				_land_hit(body, weapon, finisher, 1.0 if struck[0] == 1 else 0.25))
	var charge := float(weapon.get("charge", 0.0))
	if WeaponClass.kind_of(inventory.equipment[0]) == "staff":
		flying.glow = bolt_color()
		flying.size = 4.5 if finisher else 3.5
		if charge > 0.0:
			flying.size = 4.0 + 6.0 * charge
			flying.on_end = func(at: Vector2) -> void:
				if is_instance_valid(self) and not is_dead:
					_explode(at, charge)
	elif weapon.has("thrown") and avatar:
		flying.texture = avatar.weapon_sprite.texture
		flying.tint = avatar.weapon_sprite.modulate
		flying.spin = 5.0
	elif charge > 0.0:
		flying.trail = charge
	return flying

func _explode(at: Vector2, charge: float) -> void:
	var radius := lerpf(24.0, 60.0, charge)
	SplashRing.spawn(get_parent(), at, radius, bolt_color())
	AudioManager.play_at("slam", at)
	_deal_aoe_damage(at, radius, base_melee_damage, 140.0 * charge, 1.32 * lerpf(0.4, 2.1, charge))
	apply_screenshake(2.0 + 4.0 * charge, 0.18)

## `share`: how much of the bar this hit builds up. Special moves only spend it.
func _land_hit(body: Node2D, weapon: Dictionary, finisher: bool, share: float = 1.0) -> void:
	var hit := get_damage_data(base_melee_damage, body, 0.1, float(weapon["damage"]) * (1.22 if finisher else 1.0))
	var heavy: bool = hit.is_crit or finisher or weapon["two_handed"]
	var is_foe := body.is_in_group("enemies")
	if body.has_method("knockback"):
		var dir := (body.global_position - global_position).normalized()
		body.knockback(dir, float(weapon["push"]) * slash_reach_mult * (1.3 if finisher else 1.0), float(weapon["stagger"]))
	if body.has_method("take_damage"):
		_hurt(body, hit)
		if heavy:
			AudioManager.play("hit_heavy")
		if avatar:
			avatar.play_hit_impact(body.global_position, heavy)
	if is_foe:
		if weapon.has("hold"):
			(body as EnemyBase).hold(float(weapon["hold"]), "roots")
		if not weapon.has("special"):
			_build_bar(BUILD_RATE * float(weapon["cooldown"]) * share * (1.6 if hit.is_crit and Job.bar_name() == "Bloodlust" else 1.0))
			_chain(body, hit)
		_freeze_frame(float(weapon["stop"]) * (1.4 if finisher or hit.is_crit else 1.0))

## The whole game holds its breath for a moment when a blow lands.
func _freeze_frame(seconds: float) -> void:
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = 0.04
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0

func _exit_tree() -> void:
	Engine.time_scale = 1.0

## Shoves the camera along the blow and lets it swing back.
func _kick_camera(angle: float, strength: float) -> void:
	if not camera:
		return
	var tween := create_tween()
	tween.tween_property(camera, "offset", Vector2.from_angle(angle) * strength, 0.03)
	tween.tween_property(camera, "offset", Vector2.from_angle(angle + 2.6) * strength * 0.5, 0.05)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.09).set_ease(Tween.EASE_OUT)

func _play_melee_combo_sprite_anim(step: int) -> void:
	if not sprite or not sprite.visible or not sprite.sprite_frames: return
	var anim_name = "attack_" + str(step + 1)
	if sprite.sprite_frames.has_animation(anim_name):
		sprite.play(anim_name)
	elif sprite.sprite_frames.has_animation("attack"):
		sprite.play("attack")

func _shoot():
	var mouse_pos = aim_point()
	var dir = (mouse_pos - global_position).normalized()
	
	_face(dir)

	if BulletManager:
		if AudioManager:
			AudioManager.play("throw")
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
	var base_dir = (aim_point() - global_position).normalized()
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
