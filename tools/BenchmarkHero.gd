extends PlayerWarrior
## The hero in tools/benchmark_builds.gd: when he falls he is counted and gets up again.

var falls := 0
var lost := 0.0 # Health, all in all
var casts := 0

func _ready() -> void:
	super._ready()

func take_damage(amount: float, source_pos: Vector2 = Vector2.ZERO, should_knockback: bool = true, attacker: Node = null) -> void:
	var before := hp
	var fell := falls
	super.take_damage(amount, source_pos, should_knockback, attacker)
	lost += before if falls > fell else maxf(0.0, before - hp)

func _die() -> void:
	falls += 1
	hp = max_hp
	iframe_timer = 1.0
