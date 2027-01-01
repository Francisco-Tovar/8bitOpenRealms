extends Node
## Measures how strong every build is, by letting a simple bot play it: against the boss, and against
## packs that close in from all sides. Everyone gets the same typical gear for the level, no potions and no camp bonus.
##   godot --headless --fixed-fps 60 --path . res://tools/benchmark_builds.tscn
## Runs as fast as the computer can. Prints one line of JSON per fight, for tools/benchmark_report.py.
## PART / PARTS: run only every PARTS-th fight, to spread the work over several windows.
## ONLY: only builds whose name contains this, or one of several with | between them. REPS: fights per build (4).   SET: main, quick, weapons, talents or armor.
##
## The numbers compare builds with each other. A person dodges better than the bot, so nobody should read
## "falls" as what will happen to a player.

const LEVELS := {1: [1, 0], 10: [10, 1], 20: [15, 2], 30: [24, 3], 40: [24, 4]} # Talent points and rarity of the gear
const PACK := 12 # Two of them elites
const PACKS := 3 # One after the other
const PACKS_LIMIT := 120.0
const BOSS_LIMIT := 150.0
const ELITE_WORTH := 900.0 / 140.0 # In crabs
## Prefix and suffix on each piece, what a player who looks at stats would keep.
const AFFIXES := {
	ItemData.ItemType.WEAPON: [["Arcane", "Deft", "Mighty"], ["of the Owl", "of the Wolf", "of the Tiger"]],
	ItemData.ItemType.RING: [["Keen"], ["of the Raven", "of the Viper", "of the Ram"]],
	ItemData.ItemType.SCROLL: [["Arcane", "Deft", "Mighty"], ["of the Moth", "of the Fox", "of the Lion"]],
	ItemData.ItemType.HELMET: [["Hearty"], ["of the Eagle", "of the Monkey", "of the Bear"]],
	ItemData.ItemType.ARMOR: [["Hearty"], ["of the Ox"]], ItemData.ItemType.SHOES: [["Fleet"], ["of the Owl", "of the Falcon", "of the Tiger"]],
	ItemData.ItemType.ARTIFACT: [["Hearty"], ["of the Serpent"]], ItemData.ItemType.OFFHAND: [["Sturdy"], ["of the Mammoth"]],
}
## What a talent is worth to the player who picks the points, per unit. Only decides the order.
const TASTE := {"damage": 1.0, "crit": 0.6, "crit_damage": 0.15, "tempo": 1.0, "execute": 0.35, "first_strike": 0.2, "far": 0.3, "low_fury": 0.3,
	"vs_weak": 0.7, "dot": 1.0, "twin": 0.5, "chain": 0.35, "pierce": 0.05, "special_power": 0.35, "special_cost": 0.35, "special_size": 0.1,
	"bar_gain": 0.35, "crit_bar": 0.01, "hp_pct": 0.5, "def": 0.008, "tough": 0.9, "tough_low": 0.4, "block": 0.3, "lifesteal": 4.0,
	"parry_empower": 0.1, "parry_wave": 0.05, "evade": 1.2, "kill_heal": 1.5, "kill_burst": 0.15, "kill_bar": 0.006, "kill_tempo": 0.03,
	"roll_tempo": 0.06, "roll_slam": 0.08, "regen": 0.25, "chill": 0.2, "reach": 0.2, "undying": 0.1, "hold_chance": 0.8, "thorns": 0.03}
const WEAPON_LADDER := { # Weak, middling and strong one of each kind
	"sword": ["Iron Broadsword", "Knight's Longsword", "Knight's Longsword"], "axe": ["Battle Cleaver", "Battle Cleaver", "Battle Cleaver"],
	"dagger": ["Steel Dirk", "Assassin's Dagger", "Bloodthorn Dagger"], "greatsword": ["Crimson Greatsword", "Crimson Greatsword", "Crimson Greatsword"],
	"greataxe": ["Executioner Greataxe", "Executioner Greataxe", "Executioner Greataxe"], "hammer": ["Iron Maul", "Siege Warhammer", "Siege Warhammer"],
	"bow": ["Hunter's Shortbow", "Yew Longbow", "Thornwood Warbow"], "staff": ["Gnarled Staff", "Bonewood Staff", "Starcaller Staff"]}
const CHESTS := [["Wanderer's Leathers", "Gravewoven Robe"], ["Studded Brigandine", "Scale Hauberk"], ["Battered Half-Plate", "Sovereign Plate Cuirass"]] # By weight
const HELMETS := [["Leather Cowl", "Tarnished Circlet"], ["Bronze Barbute", "Horned Warhelm"], ["Riveted Greathelm", "Crusader Greathelm"]]
const BOOTS := [["Scout Leather Striders", "Winged Sabatons"], ["Hobnailed Marchers", "Wolfhide Boots"], ["Ironshod Greaves", "Fortress Treads"]]
const OWN_WEAPON := {"Warrior": "sword", "Druid": "bow", "Assassin": "dagger", "Barbarian": "hammer", "Necromancer": "staff", "Sorceress": "staff"}

var _gear := {}
var hero: PlayerBase
var _foes: Array[EnemyBase] = []
var _guard_left := 0.0
var _seen_shots := {}
var _side := 1.0

func _ready() -> void:
	WorldManager.enabled = false
	Camp.forget()
	TouchControls.on = true # It aims by itself
	SaveManager.path = "user://benchmark_save.json"
	var part := OS.get_environment("PART").to_int()
	var parts := maxi(1, OS.get_environment("PARTS").to_int())
	var only := OS.get_environment("ONLY")
	var reps := OS.get_environment("REPS").to_int() if OS.has_environment("REPS") else 4
	var n := 0
	for build: Dictionary in _builds(OS.get_environment("SET")):
		var title := "%s/%s/%d" % [build["job"], build["name"], build["level"]]
		if only != "" and not Array(only.split("|")).any(func(part_of: String) -> bool: return part_of in title):
			continue
		for rep in reps:
			if n % parts == part:
				seed(1000 + rep)
				for fight: String in ["boss", "packs"]:
					var result: Dictionary = await _fight(build, fight)
					var row := build.duplicate()
					row.merge({"fight": fight, "rep": rep})
					row.merge(result)
					print("BENCH ", JSON.stringify(row))
			n += 1
	print("BENCHDONE ", part)
	get_tree().quit()

# --- What is measured ---------------------------------------------------------------

func _builds(which: String) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for job: String in Job.ALL:
		var own: String = OWN_WEAPON[job]
		if which in ["", "main"]:
			all.append(_build(job, "No talents", 1, {}, own))
			for level: int in [10, 20, 30, 40]:
				all.append(_build(job, "No talents", level, {}, own))
			all.append(_build(job, "No talents, first gear", 30, {}, own, true))
			for tab in 3:
				var title: String = TalentBook.BOOK[job][tab]["name"]
				var held := "axe+axe" if job == "Barbarian" and tab == 0 else own
				for level: int in [10, 20, 30, 40]:
					all.append(_build(job, title, level, learn(job, tab, tab, LEVELS[level][0]), held if level > 9 else own))
				for other in 3:
					if other != tab:
						all.append(_build(job, "%s + %s" % [title, TalentBook.BOOK[job][other]["name"]], 30, learn(job, tab, other, LEVELS[30][0]), held))
		elif which == "quick": # Where things stand, in two minutes
			all.append(_build(job, "No talents", 1, {}, own))
			for tab in 3:
				for level: int in [10, 30]:
					all.append(_build(job, TalentBook.BOOK[job][tab]["name"], level, learn(job, tab, tab, LEVELS[level][0]), "axe+axe" if job == "Barbarian" and tab == 0 else own))
		elif which == "weapons":
			if job in ["Warrior", "Barbarian"]:
				for tab in 3:
					for kind: String in Job.of(job)["weapons"] + (["axe+axe", "sword+sword"] if job == "Barbarian" and tab == 0 else []):
						all.append(_build(job, TalentBook.BOOK[job][tab]["name"], 30, learn(job, tab, tab, LEVELS[30][0]), kind))
		elif which == "armor": # Every kind he can wear
			for tab in 3:
				for weight in Job.armor(job) + 1:
					all.append(_build(job, "%s, %s" % [TalentBook.BOOK[job][tab]["name"], ArmorWeight.NAMES[weight].to_lower()], 30, learn(job, tab, tab, LEVELS[30][0]), "axe+axe" if job == "Barbarian" and tab == 0 else own, false, weight))
		elif which == "talents": # Each full tree with one talent missing
			for tab in 3:
				var held := "axe+axe" if job == "Barbarian" and tab == 0 else own
				var full := learn(job, tab, tab, LEVELS[30][0])
				for talent: Array in TalentBook.BOOK[job][tab]["talents"]:
					var less := full.duplicate()
					less.erase(talent[0])
					all.append(_build(job, "%s - %s" % [TalentBook.BOOK[job][tab]["name"], talent[1]], 30, less, held if talent[0] != "wrath_and_fury" else "axe"))
	return all

func _build(job: String, title: String, level: int, ranks: Dictionary, weapon: String, first_gear := false, weight := -1) -> Dictionary:
	return {"armor": Job.armor(job) if weight < 0 else weight, "job": job, "name": title, "level": level, "ranks": ranks, "weapon": weapon, "first_gear": first_gear}

## Spends the points by the rules of the game: the top talent of `home` as early as it goes, then the best of
## `rest` (the same tree, or a second one), then whatever is left over.
func learn(job: String, home: int, rest: int, points: int) -> Dictionary:
	var tree := TalentComponent.new()
	tree.job = job
	tree.player_level = TalentComponent.LAST_POINT_LEVEL
	tree.firsts.assign(TalentComponent.FIRSTS.keys())
	var all := tree.defs()
	for i in points:
		var best := ""
		var most := -INF
		var has_top := false
		var has_upper := false
		for id: String in tree.ranks:
			has_top = has_top or int(all[id]["tier"]) == 3
			has_upper = has_upper or (int(all[id]["tab"]) == home and int(all[id]["tier"]) == 2)
		for id: String in all:
			if not tree.can_learn(id):
				continue
			var tab := int(all[id]["tab"])
			var tier := int(all[id]["tier"])
			var like := 0.0
			for key: String in all[id]["fx"]:
				like += float(all[id]["fx"][key]) * float(TASTE.get(key, 0.002))
			if tier == 3:
				like = 1000.0 if tab == home else -1000.0
			elif not has_top:
				like += 100.0 if tab == home else 0.0
				if tier == 2 and not has_upper and tree.get_tab_spent(home) >= 7:
					like += 50.0
			else:
				like += 100.0 if tab == rest else (50.0 if tab == home else 0.0)
			if like > most:
				most = like
				best = id
		if best == "" or most <= -500.0:
			break
		tree.ranks[best] = tree.get_rank(best) + 1
	var ranks := tree.ranks.duplicate()
	tree.free()
	return ranks

# --- Gear ---------------------------------------------------------------------------

func _piece(type: int, base: String, level: int, rarity: int) -> ItemData:
	var key := "%s/%d/%d/%d" % [base, level, rarity, Job.armor()]
	if not _gear.has(key):
		var found: Array[ItemData] = []
		while found.size() < 9:
			var item := ItemGenerator.generate_item(level, 0, rarity, type, base, Job.now(), "none")
			var kin := Job.armor()
			if ArmorWeight.of(item) >= 0:
				kin = ArmorWeight.of(item)
			elif type == ItemData.ItemType.WEAPON:
				kin = Attributes.MAIN.find(Attributes.main_of_item(item))
			var pre: String = AFFIXES[type][0][kin % AFFIXES[type][0].size()]
			var suf: String = AFFIXES[type][1][kin % AFFIXES[type][1].size()]
			var plain := item.name == base.strip_edges()
			if rarity == 0 or (rarity == 1 and not plain and item.name == "%s %s" % [pre, base.strip_edges()]) or item.name == "%s %s %s" % [pre, base.strip_edges(), suf]:
				found.append(item)
		found.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.base_melee_damage < b.base_melee_damage)
		_gear[key] = found[4] # The middle one: weapons differ by a few percent
	return _gear[key]

func _dress(level: int, held: String, first_gear: bool, weight: int) -> void:
	var rarity: int = 0 if first_gear else LEVELS[level][1]
	var rung := 0 if level < 10 or first_gear else (1 if level < 30 else 2)
	var of_level := 1 if first_gear else level
	var kinds := held.split("+")
	hero.inventory.equipment[0] = _piece(ItemData.ItemType.WEAPON, WEAPON_LADDER[kinds[0]][rung], of_level, rarity)
	if kinds.size() > 1:
		hero.inventory.equipment[6] = _piece(ItemData.ItemType.WEAPON, WEAPON_LADDER[kinds[1]][rung], of_level, rarity)
	elif Job.of(Job.now())["shield"] and not WeaponClass.KINDS[held]["two_handed"]:
		hero.inventory.equipment[6] = _piece(ItemData.ItemType.OFFHAND, ["Oak Buckler", "Iron Targe", "Bulwark Tower Shield"][rung], of_level, rarity)
	if level > 1 and not first_gear: # A new hero owns nothing else
		for worn: Array in [[ItemData.ItemType.HELMET, ["", HELMETS[weight][0], HELMETS[weight][1]]], [ItemData.ItemType.ARMOR, ["", CHESTS[weight][0], CHESTS[weight][1]]],
				[ItemData.ItemType.SHOES, ["", BOOTS[weight][0], BOOTS[weight][1]]], [ItemData.ItemType.RING, ["", "Emerald Bloodband", "Astral Ruby Loop"]],
				[ItemData.ItemType.SCROLL, ["", "Warlord's Writ", "Warlord's Writ"]], [ItemData.ItemType.ARTIFACT, ["", "Heartstone Relic", "Heartstone Relic"]]]:
			hero.inventory.equipment[InventoryComponent.slot_index_for_type(worn[0])] = _piece(worn[0], worn[1][rung], of_level, rarity)

# --- The fights ---------------------------------------------------------------------

func _fight(build: Dictionary, fight: String) -> Dictionary:
	StatBus.selected_character = build["job"]
	SaveManager.clear_character(build["job"])
	hero = load("res://tools/BenchmarkHero.tscn").instantiate()
	add_child(hero)
	for i in 3: await get_tree().physics_frame
	hero.set_process_unhandled_input(false)
	hero.level = build["level"]
	hero.apply_level_growth()
	hero.talents.job = build["job"]
	hero.talents.player_level = build["level"]
	hero.talents.firsts.assign(TalentComponent.FIRSTS.keys())
	hero.talents.ranks = build["ranks"].duplicate()
	for slot in hero.inventory.equipment.size():
		hero.inventory.equipment[slot] = null
	_dress(build["level"], build["weapon"], build["first_gear"], build["armor"])
	if Power.BOOK.has(OS.get_environment("POWER")): # POWER=echo: everybody has it
		var relic := ItemData.new()
		relic.type = Power.BOOK[OS.get_environment("POWER")]["on"] as ItemData.ItemType
		var slot := InventoryComponent.slot_index_for_type(relic.type)
		relic = hero.inventory.equipment[slot].duplicate(true) if hero.inventory.equipment[slot] else relic
		relic.power = OS.get_environment("POWER")
		hero.inventory.equipment[slot] = relic
	hero.recalculate_stats()
	hero.hp = hero.max_hp
	hero.fill_bar()
	hero.exp_required = 1e15
	hero.global_position = Vector2(128, 128)
	_guard_left = 0.0
	_seen_shots.clear()
	BulletManager.bullets.clear()

	var boss: EnemyBase = null
	if fight == "boss":
		boss = Instantiate.Minotaur(int(build["level"]) + 1)
		_enter(boss, 100.0)
	else:
		_pack(build["level"])
	var packs := 1
	var frames := 0
	while true:
		await get_tree().physics_frame
		frames += 1
		_play(1.0 / 60.0)
		for i in range(_foes.size() - 1, -1, -1):
			var foe: Variant = _foes[i]
			if is_instance_valid(foe) and not foe.is_dead:
				foe.home_chunk = Vector2i((hero.global_position / 256.0).floor()) # They never give up
				continue
			_foes.remove_at(i)
		if frames % 60 == 0:
			for thing in get_children():
				if thing is DroppedItem or "Coin" in thing.name or "Potion" in thing.name:
					thing.queue_free()
		if frames >= (BOSS_LIMIT if fight == "boss" else PACKS_LIMIT) * 60:
			break
		if _foes.is_empty():
			if fight == "boss" or packs >= PACKS:
				break
			packs += 1
			_pack(build["level"])
	var secs := frames / 60.0
	var result := {"falls": hero.falls * 60.0 / secs, "lost": hero.lost / hero.max_hp * 60.0 / secs, "casts": hero.casts * 60.0 / secs,
		"hp": hero.max_hp, "takes": hero.max_hp / (hero._armor_factor() * (1.0 - hero.talents.fx("tough"))) / EnemyBase.damage_growth(build["level"]), "pace": hero.move_speed, "tempo": hero.atk_speed_mult, "dps_sheet": hero.damage_per_second, "secs": secs}
	if fight == "boss":
		if is_instance_valid(boss) and not boss.is_dead: # Not finished in time: how long it would have taken
			result["secs"] = secs * boss.max_hp / maxf(1.0, boss.max_hp - boss.hp)
	else:
		result["secs"] = secs * (PACK - 2 + 2 * ELITE_WORTH) / maxf(0.5, float(get_meta("worth", 0.0))) # For one pack
	set_meta("worth", 0.0)
	TouchControls.held.clear()
	TouchControls.move = Vector2.ZERO
	BulletManager.bullets.clear()
	_foes.clear()
	Engine.time_scale = 1.0
	for thing in get_children():
		thing.queue_free()
	for i in 3: await get_tree().physics_frame
	return result

func _pack(level: int) -> void:
	for i in PACK:
		var foe: EnemyBase = Instantiate.EliteCrab(level) if i < 2 else Instantiate.Crab(level)
		if i > 2 and not OS.has_environment("CRABS"): # CRABS=1: as it was before there was anything else
			foe.free()
			foe = Instantiate.Rolly(level) if i % 2 == 1 else Instantiate.Flyer(level)
		_enter(foe, 120.0, TAU * i / PACK)

func _enter(foe: EnemyBase, far: float, at := 0.0) -> void:
	foe.position = hero.global_position + Vector2.from_angle(at + randf_range(-0.2, 0.2)) * far * randf_range(0.8, 1.2)
	if foe.has_node("HPBar"): # Nobody sees it, and it costs half the time
		foe.get_node("HPBar").free()
	foe.can_despawn = false
	foe.first_kill = ""
	add_child(foe)
	foe.can_despawn = false
	_foes.append(foe)
	var worth := ELITE_WORTH if foe.is_in_group("elites") else 1.0
	foe.died.connect(func(_id: String) -> void: set_meta("worth", float(get_meta("worth", 0.0)) + worth))

# --- The bot ------------------------------------------------------------------------

func _play(delta: float) -> void:
	hero.exp = 0.0
	var foe := hero.nearest_foe(hero.global_position, 2000.0)
	TouchControls.held.erase("block")
	if foe == null:
		TouchControls.move = Vector2.ZERO
		return
	var boss := foe.is_in_group("bosses")
	var way := foe.global_position - hero.global_position
	var far := way.length()
	var weapon := WeaponClass.of(hero.inventory.equipment[0])
	var ranged: bool = weapon.has("ranged")

	# Attack all the time; a shot that can be drawn is drawn to the end, and the special move comes between two of them
	var charges := ranged and hero.talents.fx("charge") > 0.0
	var can_cast := hero.whirlwind_cooldown_timer <= 0.0 and not hero.is_whirlwinding and hero.mp >= hero.special_cost() and hero._charge < 0.2 # A drawn shot is let go first
	if charges and can_cast:
		TouchControls.held.erase("attack")
		if hero._charge > 0.0:
			can_cast = false
	elif ranged and hero.talents.fx("charge") > 0.0 and hero._charge >= PlayerBase.CHARGE_TIME:
		TouchControls.held.erase("attack")
	elif far < (float(weapon["ranged"]["range"]) * hero.slash_reach_mult if ranged else 60.0):
		TouchControls.held["attack"] = true
	else:
		TouchControls.held.erase("attack")

	# Keep the distance that suits the weapon, circling; step in for the special move
	var cast_at: float = {"Warrior": 42.0, "Druid": 45.0, "Assassin": 110.0, "Barbarian": 130.0 if hero.talents.fx("leap") > 0.0 else 45.0, "Necromancer": 48.0, "Sorceress": 40.0}[Job.now()]
	var stay := (34.0 if boss else 22.0) if not ranged else float(weapon["ranged"]["range"]) * 0.6
	if can_cast and cast_at < stay:
		stay = cast_at - 5.0
	if not ranged and far > (cast_at if can_cast else stay + 8.0):
		TouchControls.held.erase("attack") # Nobody walks while he swings, and a quick weapon never rests
	if randf() < 0.01:
		_side = -_side
	if far > stay + (4.0 if not ranged or can_cast else 12.0):
		TouchControls.move = way.normalized()
	elif far < stay - (8.0 if not ranged else 12.0):
		TouchControls.move = -way.normalized()
	else:
		TouchControls.move = way.orthogonal().normalized() * _side if ranged else Vector2.ZERO
	if can_cast and far <= cast_at and not hero.is_dodging and not hero.is_blocking:
		hero.perform_whirlwind()
		if hero.is_whirlwinding:
			hero.casts += 1

	# A shot about to hit: parry it six times out of ten, or roll
	var danger := false
	for shot: BulletManager.Bullet in BulletManager.bullets:
		if shot.is_player_bullet or shot.pos.distance_to(hero.global_position) > 30.0 or shot.velocity.dot(hero.global_position - shot.pos) <= 0.0:
			continue
		if not _seen_shots.has(shot.get_instance_id()):
			_seen_shots[shot.get_instance_id()] = randf() < 0.6
		if _seen_shots[shot.get_instance_id()]:
			danger = true
	# Shaded ground: he sees three out of four in time, and walks out the shortest way; if that is too slow he rolls
	var out := Vector2.ZERO
	for zone: Telegraph in get_tree().get_nodes_in_group("telegraphs"):
		if not zone.is_open() or zone.depth(hero.global_position) > 6.0 or zone.time - zone.left() < 0.25:
			continue
		if not _seen_shots.has(zone.get_instance_id()):
			_seen_shots[zone.get_instance_id()] = randf() < 0.75
		if not _seen_shots[zone.get_instance_id()]:
			continue
		var best := 1000.0
		for i in 8:
			var step := Vector2.from_angle(TAU * i / 8.0)
			var deep := zone.depth(hero.global_position + step * 12.0)
			if -deep < best:
				best = -deep
				out = step
		TouchControls.move = out
		TouchControls.held.erase("attack")
		if zone.left() < 0.2 and zone.depth(hero.global_position) < Telegraph.BODY:
			danger = true
	var spare := Job.builds_up() or hero.mp >= hero.effective_dodge_cost + hero.special_cost() or hero.hp < hero.max_hp * 0.35
	if Escape.id() == "lich": # Two seconds without a single bolt: only when he needs them
		spare = hero.mp >= hero.effective_dodge_cost and hero.hp < hero.max_hp * 0.55
	var likes_rolling := hero.talents.fx("roll_tempo") + hero.talents.fx("roll_slam") > 0.0
	if Escape.id() == "vanish" and hero.frenzy_timer > 0.0: # Nobody hides while he is fast
		likes_rolling = false
		spare = danger and hero.hp < hero.max_hp * 0.5
	_guard_left -= delta
	if Job.can_guard() and danger and not hero.is_blocking and not hero.is_dodging and not hero.is_whirlwinding and hero._parry_recovery <= 0.0 and (Job.builds_up() or hero.mp >= 5.0):
		hero._start_blocking()
		_guard_left = 0.25
	elif spare and hero.can_roll() and not hero.is_dodging and not hero.is_whirlwinding and not hero.is_swinging and (danger or (likes_rolling and far < 90.0)):
		hero._dodge_toward(way if Escape.id() == "tackle" and likes_rolling and out == Vector2.ZERO else TouchControls.move)
	if hero.is_blocking and _guard_left > 0.0:
		TouchControls.held["block"] = true
