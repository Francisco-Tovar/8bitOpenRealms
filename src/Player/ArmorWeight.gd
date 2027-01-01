extends RefCounted
class_name ArmorWeight
## Light, medium and heavy: what chest armor, helmet and boots do besides their own stats. Heavy pieces carry
## far more armor and health (ItemGenerator), and pay for it here: he walks and strikes slower, and takes
## longer to roll again. Light ones do the opposite, and hit harder on top: he lives by killing first. Medium changes nothing, and neither does an empty slot.
## Every job has a heaviest kind it can wear (Job "armor"); anything lighter is always allowed.

enum { LIGHT, MEDIUM, HEAVY }
const NAMES := ["Light", "Medium", "Heavy"]
## How much of the whole each piece makes up, by equipment slot: chest, boots, helmet.
const SHARES := {1: 0.50, 2: 0.25, 5: 0.25}
## For a full set, by weight.
const PACE := [0.10, 0.0, -0.14] # Share of his speed
const TEMPO := [0.12, 0.0, -0.10] # Attack speed
const POWER := [0.10, 0.0, 0.0] # Damage: nothing in the way of his arms
const ROLL := [-0.20, 0.0, 0.50] # Seconds until the next roll

## LIGHT, MEDIUM or HEAVY, or -1 for anything that has no weight.
static func of(item: ItemData) -> int:
	if item == null or not SHARES.has(InventoryComponent.slot_index_for_type(item.type)):
		return -1
	return int(ItemGenerator.template_of(item).get("weight", MEDIUM))

static func _sum(worn: Array[ItemData], table: Array) -> float:
	var total := 0.0
	for slot: int in SHARES:
		var weight := of(worn[slot])
		if weight >= 0:
			total += float(table[weight]) * float(SHARES[slot])
	return total

static func pace(worn: Array[ItemData]) -> float:
	return _sum(worn, PACE)

static func tempo(worn: Array[ItemData]) -> float:
	return _sum(worn, TEMPO)

static func power(worn: Array[ItemData]) -> float:
	return _sum(worn, POWER)

static func roll_wait(worn: Array[ItemData]) -> float:
	return _sum(worn, ROLL)

## "Heavy chest armor", or just the kind of gear for everything else.
static func label(item: ItemData) -> String:
	var weight := of(item)
	var kind := ItemData.get_slot_type_name(item.type)
	return kind if weight < 0 else "%s %s" % [NAMES[weight], kind.to_lower()]

## What wearing this piece does to his feet and hands, or "".
static func describe(item: ItemData) -> String:
	var weight := of(item)
	if weight < 0:
		return ""
	var share: float = SHARES[InventoryComponent.slot_index_for_type(item.type)]
	if weight == MEDIUM:
		return "Neither slows him down nor speeds him up"
	var parts: Array[String] = ["%+.1f%% speed" % (PACE[weight] * share * 100.0), "%+.1f%% attack speed" % (TEMPO[weight] * share * 100.0)]
	if POWER[weight] != 0.0:
		parts.append("%+.1f%% damage" % (POWER[weight] * share * 100.0))
	parts.append("%s %.2f s %s" % [Escape.of()["after"], absf(ROLL[weight] * share), "sooner" if ROLL[weight] < 0.0 else "later"])
	return ", ".join(parts)
