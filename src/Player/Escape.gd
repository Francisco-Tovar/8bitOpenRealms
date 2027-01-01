extends RefCounted
class_name Escape
## How each job gets out of harm's way ("escape" in Job.ALL). PlayerBase carries it out, WarriorAvatar draws it.
##   time   seconds it lasts
##   safe   seconds in which nothing can hurt him, from its start
##   wait   seconds from its end to the next one, before talents and armor
##   cost   stamina; those whose bar builds up in a fight pay nothing
##   burst  a dash: how fast it is at its start and at its end
##   steer  he walks freely meanwhile, at this share of his speed. The same key ends it sooner
##   jump   he is there at once: how far, in pixels
##   back   away from where he aims, instead of forward
##   aims   a drawn shot stays drawn
##   after  in front of "0.2 s sooner" in the text of a piece of armor

const ALL := {
	"roll": {"name": "Roll", "icon": "FOOTWEARS/FOOTWEAR 5", "after": "rolls", "sound": "roll",
		"time": 0.45, "safe": 1.0, "wait": 1.5, "cost": 30.0, "burst": [1.25, 0.55],
		"text": "Roll through danger. Nothing can hurt you for a second. Then catch your breath for a moment before the next one."},
	"leap": {"name": "Leap", "icon": "FOOTWEARS/FOOTWEAR 8", "after": "leaps", "sound": "leap",
		"time": 0.45, "safe": 1.0, "wait": 1.5, "cost": 30.0, "burst": [1.0, 0.8], "back": true, "aims": true,
		"text": "Spring back, away from where you aim, with your eyes still on the enemy. Nothing can hurt you for a second. Then catch your breath for a moment before the next one."},
	"vanish": {"name": "Vanish", "icon": "FOOTWEARS/FOOTWEAR 6", "after": "vanishes", "sound": "vanish",
		"time": 1.0, "safe": 1.0, "wait": 1.5, "cost": 30.0, "steer": 1.2,
		"text": "Melt into the dark for a second. Enemies lose sight of you, nothing can hurt you, and you slip between them as you like. Press it again to step out sooner."},
	"tackle": {"name": "Tackle", "icon": "HELMETS/HELMET 7", "after": "tackles", "sound": "tackle",
		"time": 0.42, "safe": 1.0, "wait": 1.5, "cost": 30.0, "burst": [1.6, 1.0],
		"text": "Charge ahead with your shoulder down and shove aside whoever stands in your way, all but the biggest. Nothing can hurt you for a second."},
	"lich": {"name": "Lich Form", "icon": "HELMETS/HELMET 10", "after": "lich form", "sound": "lich",
		"time": 2.0, "safe": 2.0, "wait": 3.5, "cost": 40.0, "steer": 0.6,
		"text": "Leave your flesh behind for two seconds. As a spirit you drift slowly through your enemies, and nothing can hurt you. Press it again to return sooner."},
	"blink": {"name": "Blink", "icon": "STONES/STONE 8", "after": "blinks", "sound": "blink",
		"time": 0.1, "safe": 0.4, "wait": 0.9, "cost": 25.0, "jump": 85.0, "aims": true,
		"text": "Be somewhere else at once, a few steps ahead. Nothing can hurt you for a blink of an eye, and you are soon ready for the next one."},
}

static func id(job := Job.now()) -> String:
	return Job.of(job)["escape"]

static func of(job := Job.now()) -> Dictionary:
	return ALL[id(job)]
