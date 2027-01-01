extends RefCounted
class_name Power
## What makes a talisman or a trinket more than a handful of points: one of these, which change how he plays.
## They work for every job, do not grow with the level, and are never found on anything else. Powers makes them
## work; this is only the list, so that items can be read without loading the whole game.
## "from" is the lowest rarity that can carry it. The word goes in front of the item's name.

const SCROLL := ItemData.ItemType.SCROLL
const GEM := ItemData.ItemType.ARTIFACT
const COLOR := Color(1.0, 0.74, 0.30)
const BOOK := {
	"echo": {"word": "Echoing", "on": SCROLL, "from": ItemData.Rarity.EPIC, "text": "Every fourth attack strikes or shoots twice."},
	"storm": {"word": "Thundering", "on": SCROLL, "from": ItemData.Rarity.RARE, "text": "Once every 3 seconds, your hit calls down lightning on the foe and all around it."},
	"unbound": {"word": "Unbound", "on": SCROLL, "from": ItemData.Rarity.RARE, "text": "Every third special move costs nothing."},
	"volatile": {"word": "Volatile", "on": SCROLL, "from": ItemData.Rarity.UNCOMMON, "text": "The ground you roll, leap, tackle, blink or vanish from bursts a moment later."},
	"bloodgilt": {"word": "Bloodgilt", "on": SCROLL, "from": ItemData.Rarity.UNCOMMON, "text": "Every coin you pick up heals 2% of your health."},
	"phoenix": {"word": "Phoenix", "on": GEM, "from": ItemData.Rarity.EPIC, "text": "Once per run you rise from death with half your health."},
	"orbit": {"word": "Orbiting", "on": GEM, "from": ItemData.Rarity.RARE, "text": "Three shards circle you, cut your foes and break the shots they touch."},
	"merciless": {"word": "Merciless", "on": GEM, "from": ItemData.Rarity.RARE, "text": "Your hits kill any foe they leave below 12% health, except bosses."},
	"vengeful": {"word": "Vengeful", "on": GEM, "from": ItemData.Rarity.UNCOMMON, "text": "When you are hurt, the foes around you freeze for 1.5 seconds. Once every 8 seconds."},
	"magnetic": {"word": "Magnetic", "on": GEM, "from": ItemData.Rarity.UNCOMMON, "text": "Coins and potions fly to you, and you pick up items from twice as far."},
}
const CHANCE := [0.0, 0.25, 0.60, 1.0, 1.0] # By rarity

## A power for a new item, or "" for none.
static func roll(type: int, rarity: int, rng: RandomNumberGenerator) -> String:
	if rng.randf() >= CHANCE[rarity]:
		return ""
	var fitting := BOOK.keys().filter(func(id: String) -> bool: return BOOK[id]["on"] == type and BOOK[id]["from"] <= rarity)
	return fitting[rng.randi() % fitting.size()] if not fitting.is_empty() else ""

## `risen`: whoever reads it has used up his second life.
static func describe(item: ItemData, risen := false) -> String:
	if item == null or not BOOK.has(item.power):
		return ""
	return BOOK[item.power]["text"] + (" Spent for this run." if risen and item.power == "phoenix" else "")
