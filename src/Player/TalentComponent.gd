extends Node
class_name TalentComponent
## The talents one hero has learned, and the rules for learning more. What there is to learn for his
## job stands in TalentBook. He can earn 24 points, about a third of what all three trees cost,
## so he has to choose a build.

signal talents_changed
signal talents_reset

const FULL_RATE_LEVELS := 10 # One point per level up to here, then one every second level ...
const LAST_POINT_LEVEL := 30 # ... up to here
const KEYSTONE_TIER := 3 # Only one talent of this tier per hero, across all tabs
## Deeds worth one extra point, the first time only.
const FIRSTS := {
	"elite_crab": "elite crab",
	"elite_scorpion": "elite scorpion",
	"minotaur": "Minotaur",
	"escape": "escape",
}

const BOOK_VERSION := 2 # Saves with older trees get all their points back

var job: String = Job.now()
var ranks: Dictionary = {}
var firsts: Array[String] = [] # Keys of FIRSTS already done
var player_level: int = 1

func get_rank(talent_id: String) -> int:
	return int(ranks.get(talent_id, 0))

func defs() -> Dictionary:
	return TalentBook.tree(job)

## How much of an effect (TalentBook.FX) all his talents give together.
func fx(key: String) -> float:
	var sum := 0.0
	var all := defs()
	for id: String in ranks:
		if all.has(id):
			sum += float(all[id]["fx"].get(key, 0.0)) * int(ranks[id])
	return sum

## The tree he has put most points into, or -1.
func main_tab() -> int:
	var best := -1
	for tab in 3:
		if get_tab_spent(tab) > (get_tab_spent(best) if best >= 0 else 0):
			best = tab
	return best

func get_total_spent() -> int:
	var s := 0
	for k in ranks.keys():
		s += int(ranks[k])
	return s

func get_tab_spent(tab_idx: int) -> int:
	var s := 0
	for k in ranks.keys():
		if defs().has(k) and int(defs()[k]["tab"]) == tab_idx:
			s += int(ranks[k])
	return s

func get_total_available_points() -> int:
	return points_for_level(player_level) + firsts.size()

static func points_for_level(lvl: int) -> int:
	return clampi(lvl, 1, FULL_RATE_LEVELS) + (clampi(lvl, FULL_RATE_LEVELS, LAST_POINT_LEVEL) - FULL_RATE_LEVELS) / 2

static func max_points() -> int:
	return points_for_level(LAST_POINT_LEVEL) + FIRSTS.size()

## The level that brings the next point, or 0 when there is none left.
func next_point_level() -> int:
	for lvl in range(player_level + 1, LAST_POINT_LEVEL + 1):
		if points_for_level(lvl) > points_for_level(player_level):
			return lvl
	return 0

## The top talent already chosen instead of this one, or "".
func rival_keystone(talent_id: String) -> String:
	if int(defs()[talent_id]["tier"]) == KEYSTONE_TIER:
		for id: String in ranks:
			if id != talent_id and get_rank(id) > 0 and int(defs()[id]["tier"]) == KEYSTONE_TIER:
				return id
	return ""

func get_unspent_points() -> int:
	return max(0, get_total_available_points() - get_total_spent())

func sync_level(new_level: int) -> void:
	player_level = max(1, new_level)
	_broadcast()

## One extra point the first time something is done. False when it was done before.
func award_first(key: String) -> bool:
	if not FIRSTS.has(key) or key in firsts:
		return false
	firsts.append(key)
	_broadcast()
	return true

func can_learn(talent_id: String) -> bool:
	if not defs().has(talent_id): return false
	if get_unspent_points() <= 0: return false
	var def: Dictionary = defs()[talent_id]
	var cur := get_rank(talent_id)
	if cur >= int(def["max_rank"]): return false
	if rival_keystone(talent_id) != "": return false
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
	if not defs().has(talent_id): return "Unknown talent"
	var def: Dictionary = defs()[talent_id]
	var cur := get_rank(talent_id)
	if cur >= int(def["max_rank"]):
		return "Max Rank Reached"
	var rival := rival_keystone(talent_id)
	if rival != "":
		return "You chose %s. Only one top talent per hero." % str(defs()[rival]["name"])
	var tab_idx := int(def["tab"])
	var req_pts := int(def["min_tab_pts"])
	if get_tab_spent(tab_idx) < req_pts:
		return "Requires %d points in %s" % [req_pts, str(TalentBook.tabs(job)[tab_idx]["name"])]
	var prereqs: Array = def["prereqs"]
	if not prereqs.is_empty():
		var any_met := false
		var req_names: Array[String] = []
		for req_id in prereqs:
			if defs().has(req_id):
				req_names.append(str(defs()[req_id]["name"]))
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
		AudioManager.play("talent")
	_broadcast()
	return true

func reset_talents() -> void:
	if ranks.is_empty(): return
	ranks.clear()
	if AudioManager:
		AudioManager.play("potion")
	talents_reset.emit()
	_broadcast()

func _broadcast() -> void:
	talents_changed.emit()
	if StatBus:
		StatBus.talent_points_changed.emit(get_unspent_points())
		StatBus.talents_updated.emit()

func serialize_talents() -> Dictionary:
	return {
		"book": BOOK_VERSION,
		"ranks": ranks.duplicate(),
		"firsts": firsts.duplicate()
	}

func deserialize_talents(data: Dictionary, current_level: int = 1) -> void:
	ranks.clear()
	if int(data.get("book", 1)) == BOOK_VERSION and data.get("ranks") is Dictionary:
		for k in data["ranks"].keys():
			if defs().has(k):
				ranks[k] = clamp(int(data["ranks"][k]), 0, int(defs()[k]["max_rank"]))
	firsts.clear()
	for key in data.get("firsts", []):
		if FIRSTS.has(key) and not key in firsts:
			firsts.append(str(key))
	player_level = max(1, current_level)
	# A build from before the point limit that no longer fits gets all its points back
	if get_total_spent() > get_total_available_points() or ranks.keys().any(func(id: String) -> bool: return get_rank(id) > 0 and rival_keystone(id) != ""):
		ranks.clear()
	_broadcast()
