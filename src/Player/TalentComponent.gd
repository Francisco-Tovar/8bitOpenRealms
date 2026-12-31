extends Node
class_name TalentComponent
## SOUL-style 3-Tab Branching Talent Tree (Arms / Vanguard / Warlord)
## 4 tiers per tab, rank progression, parent prerequisites, respec, and live combat modifiers.

signal talents_changed

const TABS := [
	{"id": "arms", "name": "Berserker", "subtitle": "Offense & Cleave", "color": Color(0.76, 0.27, 0.20)},
	{"id": "vanguard", "name": "Vanguard", "subtitle": "Parry & Bulwark", "color": Color(0.22, 0.45, 0.78)},
	{"id": "warlord", "name": "Warlord", "subtitle": "Vigor & Mobility", "color": Color(0.20, 0.62, 0.36)}
]

const TALENT_DEFS := {
	# ── TAB 0: ARMS / BERSERKER ──────────────────────────────────────────
	"iron_might": {
		"tab": 0, "tier": 0, "col": 1, "max_rank": 5, "min_tab_pts": 0, "prereqs": [],
		"name": "Iron Might",
		"icon": "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 4.png",
		"desc": "+8% Melee Damage and +2 ATT per rank."
	},
	"keen_edge": {
		"tab": 0, "tier": 1, "col": 0, "max_rank": 3, "min_tab_pts": 1, "prereqs": ["iron_might"],
		"name": "Keen Edge",
		"icon": "res://src/Assets/INVENTORY ICONS/DAGGERS/DAGGER 7.png",
		"desc": "+5% Critical Chance and +15% Critical Damage per rank."
	},
	"swift_strikes": {
		"tab": 0, "tier": 1, "col": 1, "max_rank": 3, "min_tab_pts": 1, "prereqs": ["iron_might"],
		"name": "Battle Tempo",
		"icon": "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 7.png",
		"desc": "+2 DEX and +10% Attack Speed per rank."
	},
	"wide_cleave": {
		"tab": 0, "tier": 1, "col": 2, "max_rank": 3, "min_tab_pts": 1, "prereqs": ["iron_might"],
		"name": "Sweeping Blade",
		"icon": "res://src/Assets/INVENTORY ICONS/AXES/AXE 5.png",
		"desc": "+15% Melee Slash Reach and Knockback force per rank."
	},
	"executioner": {
		"tab": 0, "tier": 2, "col": 0, "max_rank": 3, "min_tab_pts": 4, "prereqs": ["keen_edge"],
		"name": "Executioner",
		"icon": "res://src/Assets/INVENTORY ICONS/AXES/AXE 9.png",
		"desc": "Deal +18% bonus damage per rank to enemies below 40% HP."
	},
	"whirlwind_mastery": {
		"tab": 0, "tier": 2, "col": 2, "max_rank": 3, "min_tab_pts": 4, "prereqs": ["wide_cleave"],
		"name": "Whirlwind Mastery",
		"icon": "res://src/Assets/INVENTORY ICONS/AXES/AXE 10.png",
		"desc": "[Q] Whirlwind Spin costs 5 less Stamina and deals +22% damage per rank."
	},
	"bloodlust": {
		"tab": 0, "tier": 3, "col": 1, "max_rank": 1, "min_tab_pts": 8, "prereqs": ["executioner", "whirlwind_mastery"],
		"name": "Avatar of Slaughter",
		"icon": "res://src/Assets/INVENTORY ICONS/SWORDS/SWORD 9.png",
		"desc": "KEYSTONE: Slaying a foe heals 6% Max HP and grants +25% Speed & Attack Tempo for 4s."
	},

	# ── TAB 1: VANGUARD / PROTECTION ─────────────────────────────────────
	"shield_wall": {
		"tab": 1, "tier": 0, "col": 1, "max_rank": 5, "min_tab_pts": 0, "prereqs": [],
		"name": "Ironclad Bulwark",
		"icon": "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 3.png",
		"desc": "+3 DEF and +5% Block Damage Reduction per rank."
	},
	"riposte": {
		"tab": 1, "tier": 1, "col": 0, "max_rank": 3, "min_tab_pts": 1, "prereqs": ["shield_wall"],
		"name": "Sword Parry",
		"icon": "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 1.png",
		"desc": "Timed [RMB] Parry unleashes a shockwave for 75% melee damage per rank and restores 12 Stamina."
	},
	"stalwart_guard": {
		"tab": 1, "tier": 1, "col": 1, "max_rank": 3, "min_tab_pts": 1, "prereqs": ["shield_wall"],
		"name": "Stalwart Guard",
		"icon": "res://src/Assets/INVENTORY ICONS/ARMORS/ARMOR 4.png",
		"desc": "+20 Max HP and -20% Stamina cost when blocking per rank."
	},
	"thorns": {
		"tab": 1, "tier": 1, "col": 2, "max_rank": 3, "min_tab_pts": 1, "prereqs": ["shield_wall"],
		"name": "Spiked Mail",
		"icon": "res://src/Assets/INVENTORY ICONS/HELMETS/HELMET 3.png",
		"desc": "Attackers suffer (12 + 50% DEF) retaliation damage per rank on contact or block."
	},
	"concussive_bash": {
		"tab": 1, "tier": 2, "col": 0, "max_rank": 2, "min_tab_pts": 4, "prereqs": ["riposte"],
		"name": "Shield Slam",
		"icon": "res://src/Assets/INVENTORY ICONS/HAMMERS/HAMMER 6.png",
		"desc": "Parrying empowers your next melee strike by +45% damage per rank."
	},
	"unbreakable": {
		"tab": 1, "tier": 2, "col": 2, "max_rank": 3, "min_tab_pts": 4, "prereqs": ["thorns"],
		"name": "Unbreakable",
		"icon": "res://src/Assets/INVENTORY ICONS/SHIELDS/SHIELD 5.png",
		"desc": "Take 8% less damage per rank while below 50% HP."
	},
	"aegis_of_kings": {
		"tab": 1, "tier": 3, "col": 1, "max_rank": 1, "min_tab_pts": 8, "prereqs": ["concussive_bash", "unbreakable"],
		"name": "Aegis of the Realm",
		"icon": "res://src/Assets/INVENTORY ICONS/HELMETS/HELMET 5.png",
		"desc": "KEYSTONE: Successful Parries vaporize enemy bullets within 72px and grant 1.0s Invulnerability."
	},

	# ── TAB 2: WARLORD / SURVIVAL ────────────────────────────────────────
	"vital_blood": {
		"tab": 2, "tier": 0, "col": 1, "max_rank": 5, "min_tab_pts": 0, "prereqs": [],
		"name": "Vitality of the Bear",
		"icon": "res://src/Assets/INVENTORY ICONS/POTIONS/POTION 1.png",
		"desc": "+8% Max HP and +2 VIT per rank."
	},
	"battle_breathing": {
		"tab": 2, "tier": 1, "col": 0, "max_rank": 3, "min_tab_pts": 1, "prereqs": ["vital_blood"],
		"name": "Battle Breathing",
		"icon": "res://src/Assets/INVENTORY ICONS/SCROLLS/SCROLL 3.png",
		"desc": "+2 WIS, +15 Max Stamina, and +20% Stamina Regen per rank."
	},
	"fleet_footwork": {
		"tab": 2, "tier": 1, "col": 1, "max_rank": 3, "min_tab_pts": 1, "prereqs": ["vital_blood"],
		"name": "Fleet Footwork",
		"icon": "res://src/Assets/INVENTORY ICONS/FOOTWEARS/FOOTWEAR 5.png",
		"desc": "+2 SPD and -5 Stamina cost on [Space] Heroic Leap / Dash per rank."
	},
	"alchemist_vigor": {
		"tab": 2, "tier": 1, "col": 2, "max_rank": 3, "min_tab_pts": 1, "prereqs": ["vital_blood"],
		"name": "Field Alchemy",
		"icon": "res://src/Assets/INVENTORY ICONS/POTIONS/POTION 6.png",
		"desc": "Potions heal and restore +18% more per rank."
	},
	"thunderous_leap": {
		"tab": 2, "tier": 2, "col": 1, "max_rank": 3, "min_tab_pts": 4, "prereqs": ["fleet_footwork"],
		"name": "Thunderous Leap",
		"icon": "res://src/Assets/INVENTORY ICONS/HAMMERS/HAMMER 9.png",
		"desc": "[Space] Heroic Leap slams the ground on landing for 65% melee damage per rank in a 46px AoE."
	},
	"treasure_hunter": {
		"tab": 2, "tier": 2, "col": 2, "max_rank": 2, "min_tab_pts": 4, "prereqs": ["alchemist_vigor"],
		"name": "Spoils of War",
		"icon": "res://src/Assets/INVENTORY ICONS/RINGS/RING 4.png",
		"desc": "+25% Gold collected and +20% Experience gained per rank."
	},
	"undying_rage": {
		"tab": 2, "tier": 3, "col": 1, "max_rank": 1, "min_tab_pts": 8, "prereqs": ["thunderous_leap"],
		"name": "Undying Warlord",
		"icon": "res://src/Assets/INVENTORY ICONS/STONES/STONE 5.png",
		"desc": "KEYSTONE: Fatal damage instead heals you to 35% Max HP with a shockwave (60s cooldown)."
	}
}

var ranks: Dictionary = {}
var bonus_points: int = 0
var player_level: int = 1

func get_rank(talent_id: String) -> int:
	return int(ranks.get(talent_id, 0))

func get_total_spent() -> int:
	var s := 0
	for k in ranks.keys():
		s += int(ranks[k])
	return s

func get_tab_spent(tab_idx: int) -> int:
	var s := 0
	for k in ranks.keys():
		if TALENT_DEFS.has(k) and int(TALENT_DEFS[k]["tab"]) == tab_idx:
			s += int(ranks[k])
	return s

func get_total_available_points() -> int:
	# 1 point at Level 1, +1 per level thereafter, plus any boss bonus points
	return max(1, player_level) + bonus_points

func get_unspent_points() -> int:
	return max(0, get_total_available_points() - get_total_spent())

func sync_level(new_level: int) -> void:
	player_level = max(1, new_level)
	_broadcast()

func add_bonus_points(amount: int) -> void:
	bonus_points += max(0, amount)
	_broadcast()

func can_learn(talent_id: String) -> bool:
	if not TALENT_DEFS.has(talent_id): return false
	if get_unspent_points() <= 0: return false
	var def: Dictionary = TALENT_DEFS[talent_id]
	var cur := get_rank(talent_id)
	if cur >= int(def["max_rank"]): return false
	if get_tab_spent(int(def["tab"])) < int(def["min_tab_pts"]):
		return false
	var prereqs: Array = def["prereqs"]
	if not prereqs.is_empty():
		var any_met := false
		for req_id in prereqs:
			if get_rank(str(req_id)) > 0:
				any_met = true
				break
		if not any_met:
			return false
	return true

func get_lock_reason(talent_id: String) -> String:
	if not TALENT_DEFS.has(talent_id): return "Unknown talent"
	var def: Dictionary = TALENT_DEFS[talent_id]
	var cur := get_rank(talent_id)
	if cur >= int(def["max_rank"]):
		return "Max Rank Reached"
	var tab_idx := int(def["tab"])
	var req_pts := int(def["min_tab_pts"])
	if get_tab_spent(tab_idx) < req_pts:
		return "Requires %d points in %s" % [req_pts, str(TABS[tab_idx]["name"])]
	var prereqs: Array = def["prereqs"]
	if not prereqs.is_empty():
		var any_met := false
		var req_names: Array[String] = []
		for req_id in prereqs:
			if TALENT_DEFS.has(req_id):
				req_names.append(str(TALENT_DEFS[req_id]["name"]))
			if get_rank(str(req_id)) > 0:
				any_met = true
		if not any_met:
			return "Requires: " + " or ".join(req_names)
	if get_unspent_points() <= 0:
		return "No Talent Points available"
	return "Click to Spend 1 Point"

func learn_talent(talent_id: String) -> bool:
	if not can_learn(talent_id): return false
	ranks[talent_id] = get_rank(talent_id) + 1
	if AudioManager:
		AudioManager.play_pickup()
	_broadcast()
	return true

func reset_talents() -> void:
	if ranks.is_empty(): return
	ranks.clear()
	if AudioManager:
		AudioManager.play_potion()
	_broadcast()

func _broadcast() -> void:
	talents_changed.emit()
	if StatBus:
		StatBus.talent_points_changed.emit(get_unspent_points())
		StatBus.talents_updated.emit()

func get_stat_modifiers() -> Dictionary:
	return {
		"att": get_rank("iron_might") * 2,
		"def": get_rank("shield_wall") * 3,
		"spd": get_rank("fleet_footwork") * 2,
		"dex": get_rank("swift_strikes") * 2,
		"vit": get_rank("vital_blood") * 2,
		"wis": get_rank("battle_breathing") * 2,
		"flat_hp": float(get_rank("stalwart_guard") * 20),
		"flat_mp": float(get_rank("battle_breathing") * 15),
		"hp_pct": float(get_rank("vital_blood")) * 0.08,
		"melee_pct": float(get_rank("iron_might")) * 0.08,
		"crit_chance": float(get_rank("keen_edge")) * 0.05,
		"crit_damage": float(get_rank("keen_edge")) * 0.15,
		"atk_speed_pct": float(get_rank("swift_strikes")) * 0.10,
		"slash_reach_pct": float(get_rank("wide_cleave")) * 0.15,
		"potion_mult": 1.0 + float(get_rank("alchemist_vigor")) * 0.18,
		"mp_regen_mult": 1.0 + float(get_rank("battle_breathing")) * 0.20,
		"dodge_cost_reduction": float(get_rank("fleet_footwork") * 5),
		"block_reduction": float(get_rank("shield_wall")) * 0.05,
		"block_cost_mult": max(0.25, 1.0 - float(get_rank("stalwart_guard")) * 0.20),
		"gold_mult": 1.0 + float(get_rank("treasure_hunter")) * 0.25,
		"exp_mult": 1.0 + float(get_rank("treasure_hunter")) * 0.20
	}

func serialize_talents() -> Dictionary:
	return {
		"ranks": ranks.duplicate(),
		"bonus_points": bonus_points
	}

func deserialize_talents(data: Dictionary, current_level: int = 1) -> void:
	ranks.clear()
	if data.has("ranks") and data["ranks"] is Dictionary:
		for k in data["ranks"].keys():
			if TALENT_DEFS.has(k):
				ranks[k] = clamp(int(data["ranks"][k]), 0, int(TALENT_DEFS[k]["max_rank"]))
	bonus_points = int(data.get("bonus_points", 0))
	player_level = max(1, current_level)
	_broadcast()
