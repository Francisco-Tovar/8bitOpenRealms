extends Node2D
class_name Powers
## Makes the powers of his talisman and his trinket (Power) come true.

const ECHO_EVERY := 4
const STORM_EVERY := 3.0
const STORM_HIT := 2.5
const STORM_SIZE := 36.0
const FREE_EVERY := 3
const BURST_WAIT := 0.25
const BURST_HIT := 1.8
const BURST_SIZE := 44.0
const COIN_HEAL := 0.02
const ORBIT_HIT := 0.25
const ORBIT_REST := 0.6 # Before the shards cut the same foe again
const ORBIT_SIZE := 28.0
const MERCY := 0.12
const FREEZE_EVERY := 8.0
const FREEZE_SIZE := 90.0
const PULL_SIZE := 110.0
const PULL_SPEED := 230.0

var hero: PlayerBase
var risen := false # He has used up his second life. Kept with the run (WorldManager)
var _on := {}
var _attacks := 0
var _specials := 0
var _storm_wait := 0.0
var _freeze_wait := 0.0
var _turn := 0.0
var _cut := {} # Foe -> seconds until the shards cut it again
var _slashes := [] # Second blows that are still to be seen: [angle, reach, age]

func has(id: String) -> bool:
	return _on.has(id)

func refresh(worn: Array[ItemData]) -> void:
	_on.clear()
	for item in worn:
		if item and Power.BOOK.has(item.power) and Power.BOOK[item.power]["on"] == item.type:
			_on[item.power] = true
	hero.pickup_reach = PlayerBase.PICKUP_REACH * (2.0 if has("magnetic") else 1.0)
	queue_redraw()

func _physics_process(delta: float) -> void:
	_storm_wait -= delta
	_freeze_wait -= delta
	if has("magnetic"):
		_pull(delta)
	if has("orbit"):
		_circle(delta)
	for slash: Array in _slashes:
		slash[2] += delta
	_slashes = _slashes.filter(func(slash: Array) -> bool: return slash[2] < 0.16)
	if has("orbit") or not _slashes.is_empty():
		queue_redraw()

## Called with every attack. True when this one is done twice.
func echoes() -> bool:
	if not has("echo"):
		return false
	_attacks = (_attacks + 1) % ECHO_EVERY
	return _attacks == 0

## The second blow of a swing, right behind the first, on everyone the first one struck.
func strike_again(bodies: Array, weapon: Dictionary, finisher: bool, aim: float, reach: float) -> void:
	await get_tree().create_timer(0.12).timeout
	if not is_inside_tree() or hero.is_dead:
		return
	_slashes.append([aim, 30.0 * reach, 0.0])
	queue_redraw()
	AudioManager.play(weapon["sound"], -2.0)
	for body: Variant in bodies:
		if is_instance_valid(body) and not body.is_queued_for_deletion() and not ("is_dead" in body and body.is_dead):
			hero._land_hit(body, weapon, finisher, 0.25)

## Every hit on a living foe, after its damage was dealt.
func after_hit(foe: EnemyBase) -> void:
	if has("storm") and _storm_wait <= 0.0:
		_storm_wait = STORM_EVERY
		_thunder.call_deferred(foe.global_position)

func _thunder(at: Vector2) -> void:
	if not is_inside_tree() or hero.is_dead:
		return
	var color := Color(0.75, 0.9, 1.0)
	for i in 2:
		LightningArc.spawn(hero.get_parent(), at + Vector2(randf_range(-24.0, 24.0), -120.0), at, color)
	SplashRing.spawn(hero.get_parent(), at, STORM_SIZE, color)
	AudioManager.play_at("slam", at)
	hero._deal_aoe_damage(at, STORM_SIZE, hero.base_melee_damage, 0.0, STORM_HIT)

## What a hit takes off a foe: all that is left, if that is little.
func finish_off(foe: EnemyBase, damage: float) -> float:
	if has("merciless") and not foe.is_in_group("bosses") and foe.hp - damage < foe.max_hp * MERCY:
		return maxf(damage, foe.hp)
	return damage

func next_special_is_free() -> bool:
	return has("unbound") and _specials % FREE_EVERY == FREE_EVERY - 1

func on_special() -> void:
	_specials += 1

func on_escape(from: Vector2) -> void:
	if not has("volatile"):
		return
	await get_tree().create_timer(BURST_WAIT).timeout
	if not is_inside_tree() or hero.is_dead:
		return
	SplashRing.spawn(hero.get_parent(), from, BURST_SIZE, Color(1.0, 0.6, 0.25))
	AudioManager.play_at("slam", from)
	hero._deal_aoe_damage(from, BURST_SIZE, hero.base_melee_damage, 120.0, BURST_HIT)

func on_coin() -> void:
	if has("bloodgilt"):
		hero.mend(hero.max_hp * COIN_HEAL)

func on_hurt() -> void:
	if not has("vengeful") or _freeze_wait > 0.0:
		return
	_freeze_wait = FREEZE_EVERY
	hero.trigger_ring_fx(FREEZE_SIZE, Color(0.55, 0.9, 1.0))
	for foe in hero.foes_near(hero.global_position, FREEZE_SIZE):
		foe.hold(1.5, "ice")

## Death has come for him. True when it goes away again with empty hands.
func cheat_death() -> bool:
	if risen or not has("phoenix"):
		return false
	risen = true
	hero.hp = hero.max_hp * 0.5
	hero.iframe_timer = 2.5
	hero.trigger_ring_fx(90.0, Color(1.0, 0.55, 0.15))
	SplashRing.spawn(hero.get_parent(), hero.global_position, 90.0, Color(1.0, 0.5, 0.15))
	hero._deal_aoe_damage(hero.global_position, 90.0, hero.base_melee_damage, 260.0, 3.0)
	hero.apply_screenshake(8.0, 0.35)
	AudioManager.play("raise")
	AudioManager.play("slam")
	StatBus.hp_changed.emit(hero.hp, hero.max_hp)
	StatBus.spawn_text.emit(hero.global_position + Vector2(0, -14), "RISEN FROM THE ASHES!", Power.COLOR, true)
	return true

## Coins are picked up by touch, potions as soon as they reach him.
func _pull(delta: float) -> void:
	for thing: Node2D in get_tree().get_nodes_in_group("gold") + get_tree().get_nodes_in_group("potions"):
		var way := hero.global_position - thing.global_position
		if way.length() > PULL_SIZE or thing.is_queued_for_deletion():
			continue
		var potion := thing as DroppedItem
		if potion and (potion.is_flying or not hero.inventory.has_room_for(potion.item_resource)):
			continue
		thing.global_position += way.limit_length(PULL_SPEED * delta)
		if potion and way.length() < 10.0:
			potion.pick_up(hero)

func shard(i: int) -> Vector2:
	return (Vector2.from_angle(_turn + TAU * i / 3.0) * ORBIT_SIZE).round()

func _circle(delta: float) -> void:
	_turn = fposmod(_turn + delta * 3.6, TAU)
	for foe: Variant in _cut.keys():
		_cut[foe] -= delta
		if not is_instance_valid(foe) or _cut[foe] <= 0.0:
			_cut.erase(foe)
	for foe in hero.foes_near(global_position, ORBIT_SIZE + 24.0):
		if _cut.has(foe):
			continue
		for i in 3:
			if foe.global_position.distance_to(global_position + shard(i)) < 15.0:
				_cut[foe] = ORBIT_REST
				hero.strike(foe, ORBIT_HIT)
				break
	for n in range(BulletManager.bullets.size() - 1, -1, -1):
		var shot := BulletManager.bullets[n]
		if shot.is_player_bullet or shot.pos.distance_to(global_position) > ORBIT_SIZE + 10.0:
			continue
		for i in 3:
			if shot.pos.distance_to(global_position + shard(i)) < 8.0:
				SplashRing.spawn(hero.get_parent(), shot.pos, 7.0, Power.COLOR)
				BulletManager.bullets.remove_at(n)
				break

func _draw() -> void:
	if has("orbit"):
		for i in 3:
			var at := shard(i)
			for back in 3: # A short trail
				draw_circle((Vector2.from_angle(_turn + TAU * i / 3.0 - 0.16 * (back + 1)) * ORBIT_SIZE).round(), 2.0 - back * 0.5, Color(Power.COLOR, 0.4 - back * 0.12))
			for layer: Array in [[5.0, Color(0.05, 0.04, 0.06)], [4.0, Power.COLOR], [2.0, Color(1.0, 0.95, 0.8)]]:
				var s: float = layer[0]
				draw_colored_polygon(PackedVector2Array([at + Vector2(0, -s), at + Vector2(s * 0.7, 0), at + Vector2(0, s), at + Vector2(-s * 0.7, 0)]), layer[1])
	for slash: Array in _slashes:
		var part: float = slash[2] / 0.16
		var from: float = slash[0] - 1.0 + part * 0.5
		draw_arc(Vector2.ZERO, slash[1], from, from + 1.5, 16, Color(Power.COLOR, 0.9 * (1.0 - part)), 5.0 * (1.0 - part) + 1.0)
