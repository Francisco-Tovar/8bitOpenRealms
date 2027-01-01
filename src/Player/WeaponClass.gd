extends RefCounted
class_name WeaponClass
## How each kind of weapon handles. Light ones are quick and weak, heavy ones wind up and hit hard;
## damage per second is close within each group. Two-handed weapons give up the shield and the block, so
## at the same level and rarity they must do clearly more damage (tools/test_gameplay.gd checks this).
##
## swing: seconds the whole animation takes     cooldown: seconds from one swing to the next
## windup / strike: where in the swing the blow starts and ends (it only hurts in between)
## ease: below 1 snaps out and slows down, above 1 gathers speed and lands with a stop
## damage: multiplies the hit    push / stagger: how far and how long foes are thrown off
## ranged: instead of a swing it sends a shot this far and fast; reach and smear are not used
## thrown: the weapon itself flies, spinning, and he draws the next one
## shake / stop: camera kick and freeze-frame on impact    reach, smear: hit range and trail radius

const UNARMED := "unarmed"
const KINDS := {
	"unarmed": {"label": "Bare hands", "two_handed": false, "swing": 0.24, "cooldown": 0.38, "windup": 0.18, "strike": 0.58, "ease": 0.6,
		"damage": 0.75, "push": 90.0, "stagger": 0.05, "shake": 1.5, "stop": 0.02, "reach": 0.85, "smear": 14.0, "sound": "swing_light"},
	"dagger": {"label": "Dagger", "two_handed": false, "swing": 0.22, "cooldown": 0.32, "windup": 0.15, "strike": 0.58, "ease": 0.6,
		"damage": 0.78, "push": 80.0, "stagger": 0.05, "shake": 1.5, "stop": 0.02, "reach": 0.9, "smear": 15.0, "sound": "swing_light"},
	# What a dagger is in the hands of a job that throws them (Job "throws")
	"thrown dagger": {"label": "Throwing dagger", "two_handed": false, "swing": 0.27, "cooldown": 0.36, "windup": 0.34, "strike": 0.5, "ease": 0.6,
		"damage": 0.76, "push": 55.0, "stagger": 0.05, "shake": 1.2, "stop": 0.0, "reach": 1.0, "smear": 0.0, "sound": "throw", "thrown": true,
		"ranged": {"range": 150.0, "speed": 330.0, "pierce": 0}},
	"sword": {"label": "Sword", "two_handed": false, "swing": 0.34, "cooldown": 0.48, "windup": 0.27, "strike": 0.60, "ease": 0.7,
		"damage": 1.15, "push": 150.0, "stagger": 0.11, "shake": 3.0, "stop": 0.04, "reach": 1.0, "smear": 19.5, "sound": "swing"},
	"axe": {"label": "Axe", "two_handed": false, "swing": 0.40, "cooldown": 0.56, "windup": 0.32, "strike": 0.60, "ease": 1.0,
		"damage": 1.28, "push": 175.0, "stagger": 0.14, "shake": 3.6, "stop": 0.05, "reach": 1.0, "smear": 19.0, "sound": "swing"},
	"greatsword": {"label": "Greatsword", "two_handed": true, "swing": 0.50, "cooldown": 0.68, "windup": 0.36, "strike": 0.62, "ease": 1.2,
		"damage": 2.18, "push": 215.0, "stagger": 0.20, "shake": 4.6, "stop": 0.065, "reach": 1.2, "smear": 24.0, "sound": "swing_heavy"},
	"greataxe": {"label": "Greataxe", "two_handed": true, "swing": 0.54, "cooldown": 0.74, "windup": 0.39, "strike": 0.62, "ease": 1.5,
		"damage": 2.28, "push": 235.0, "stagger": 0.23, "shake": 5.4, "stop": 0.075, "reach": 1.15, "smear": 22.0, "sound": "swing_heavy"},
	"hammer": {"label": "Hammer", "two_handed": true, "swing": 0.62, "cooldown": 0.84, "windup": 0.44, "strike": 0.62, "ease": 1.8,
		"damage": 2.80, "push": 285.0, "stagger": 0.32, "shake": 7.0, "stop": 0.10, "reach": 1.15, "smear": 24.0, "sound": "swing_heavy"},
	"bow": {"label": "Bow", "two_handed": true, "swing": 0.42, "cooldown": 0.54, "windup": 0.45, "strike": 0.55, "ease": 1.0,
		"damage": 1.20, "push": 70.0, "stagger": 0.08, "shake": 1.6, "stop": 0.0, "reach": 1.0, "smear": 0.0, "sound": "bow",
		"ranged": {"range": 215.0, "speed": 360.0, "pierce": 0}},
	"staff": {"label": "Staff", "two_handed": true, "swing": 0.46, "cooldown": 0.62, "windup": 0.45, "strike": 0.55, "ease": 1.0,
		"damage": 1.32, "push": 95.0, "stagger": 0.10, "shake": 2.0, "stop": 0.0, "reach": 1.0, "smear": 0.0, "sound": "cast",
		"ranged": {"range": 175.0, "speed": 245.0, "pierce": 1}},
}

static func kind_of(item: ItemData) -> String:
	if item == null:
		return UNARMED
	var nm := item.name.to_lower()
	var ic := item.icon_path.to_lower()
	if "bows/" in ic or nm.ends_with("bow") or "bow of" in nm:
		return "bow"
	if "magic staffs/" in ic or "staff" in nm:
		return "staff"
	if "dagger" in nm or "dirk" in nm or "knife" in nm or "shiv" in nm or "daggers/" in ic:
		return "dagger"
	if "greataxe" in nm or "executioner" in nm or "halberd" in nm:
		return "greataxe"
	if "hammer" in nm or "maul" in nm or "hammers/" in ic:
		return "hammer"
	if "axe" in nm or "cleaver" in nm or "axes/" in ic:
		return "axe"
	if "greatsword" in nm or "claymore" in nm:
		return "greatsword"
	return "sword"

static func of(item: ItemData) -> Dictionary:
	var kind := kind_of(item)
	return KINDS["thrown " + kind if kind == Job.of(Job.now()).get("throws", "") else kind]

static func is_two_handed(item: ItemData) -> bool:
	return item != null and item.type == ItemData.ItemType.WEAPON and bool(of(item)["two_handed"])

## One line for item cards, e.g. "Two-handed hammer · 1.2 hits per second"
static func describe(item: ItemData) -> String:
	var w := of(item)
	return "%s %s · %.1f %s per second" % ["Two-handed" if w["two_handed"] else "One-handed", str(w["label"]).to_lower(), 1.0 / float(w["cooldown"]), "throws" if w.has("thrown") else ("shots" if w.has("ranged") else "hits")]
