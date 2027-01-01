extends Node2D
class_name HeroHelper
## Fights beside the hero for a while: the Assassin's shade, which stands and throws, or the dead the
## Necromancer calls up. Ghosts float after enemies and through walls; skeletons stand up from where
## somebody died, walk, and last longer. Enemies go for the skeletons and can break them; they take no
## notice of the others.

const GHOST := preload("res://src/Assets/kenney_tiny-dungeon/Tiles/tile_0121.png")
const BONES := "res://src/Assets/Characters/SKELETON_RETRO/"
## seconds he stays, hits as a share of a plain one, rest between two of them, pace, how close he goes to a foe
const KINDS := {
	"shade": {"life": 4.0, "hits": 0.90, "rest": 0.5, "pace": 0.0, "near": 0.0},
	"ghost": {"life": 10.0, "hits": 0.50, "rest": 0.8, "pace": 95.0, "near": 14.0},
	"skeleton": {"life": 30.0, "hits": 0.625, "rest": 0.8, "pace": 115.0, "near": 16.0},
	"archer": {"life": 30.0, "hits": 0.494, "rest": 0.8, "pace": 115.0, "near": 95.0}, # An arrow is worth 1.32 of a blow
}
const MOST_DEAD := 3 # Of each kind
const SIGHT := 190.0
const TOUGH := 0.55 # Health of a skeleton, as a share of his master's. His master's armor counts for him as well
const REST_AFTER_HIT := 0.3 # Like the hero, he cannot be hurt by everything at once
const SHATTER := 0.5 # Seconds his bones fly about
const RISE := 0.5 # Seconds a skeleton takes to climb out of the ground, and to fall back into it

var hero: PlayerBase
var kind: String
var life: float
var hp := 0.0
var max_hp := 0.0
var _safe := 0.0
var _broken := -1.0 # Seconds since he was broken; below zero he stands
var _wait := 0.25
var _age := 0.0
var _lost := 0.0 # Seconds without getting back to his master
var _swing := 1.0 # 0 to 1 through a blow or a shot
var _steps := 0.0
var _view := ""
var _picture := Sprite2D.new()
var _arm := Sprite2D.new()

static func spawn(master: PlayerBase, at: Vector2, what: String) -> HeroHelper:
	var helper := HeroHelper.new()
	helper.hero = master
	helper.kind = what
	helper.life = KINDS[what]["life"]
	helper.position = at
	var picture := helper._picture
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	helper.add_child(picture)
	match what:
		"shade":
			picture.texture = master.avatar._own("silhouette")
			picture.modulate = Color(0.35, 0.40, 0.75, 0.8)
			picture.flip_h = master.avatar.is_facing_left()
		"ghost":
			picture.texture = GHOST
			picture.modulate = Color(0.55, 1.25, 0.75, 0.85)
		_:
			picture.centered = false
			picture.region_enabled = true
			helper._wait = RISE
			helper.max_hp = master.max_hp * TOUGH
			helper.hp = helper.max_hp
			helper._arm.texture = load(BONES + ("bow" if what == "archer" else "sword") + ".png")
			helper._arm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			helper.add_child(helper._arm)
			helper._draw_bones()
			SplashRing.spawn(master.get_parent(), at, 14.0, Color(0.35, 0.75, 0.45))
	helper.add_to_group("helpers")
	master.get_parent().add_child(helper)
	return helper

func is_skeleton() -> bool:
	return kind in ["skeleton", "archer"]

func can_be_hit() -> bool:
	return is_skeleton() and _broken < 0.0 and _age >= RISE and life - _age > RISE

func take_damage(amount: float, _from := Vector2.ZERO) -> void:
	if not can_be_hit() or _safe > 0.0:
		return
	_safe = REST_AFTER_HIT
	hp -= amount * hero._armor_factor()
	_picture.modulate = Color(4, 4, 4)
	create_tween().tween_property(_picture, "modulate", Color.WHITE, 0.12)
	if hp <= 0.0:
		_broken = 0.0
		_picture.visible = false
		_arm.visible = false
		remove_from_group("helpers")
		AudioManager.play_at("bones", global_position)
	queue_redraw()

## Calls up the dead after a Soul Harvest. Each of the `slain` ([place, by a critical hit]) stands up as a
## skeleton, with a bow if the blow was critical. There are never more than three of each kind: a fourth
## sends off the oldest. Ghosts only fill up to three in all; if nobody died, they take the places that are free.
static func raise(master: PlayerBase, slain: Array, torn: Array) -> void:
	var dead := {"ghost": [], "skeleton": [], "archer": []}
	for helper: HeroHelper in master.get_tree().get_nodes_in_group("helpers"):
		if helper.hero == master and dead.has(helper.kind) and not helper.is_queued_for_deletion() and helper._age < helper.life:
			dead[helper.kind].append(helper)
	var standing: int = dead["skeleton"].size() + dead["archer"].size()
	if slain.is_empty():
		for old: HeroHelper in dead["ghost"]: # Called anew
			old.queue_free()
		for i in MOST_DEAD - standing:
			spawn(master, torn[i] if i < torn.size() else master.global_position + Vector2.from_angle(TAU * i / MOST_DEAD) * 24.0, "ghost")
		return
	for kind_of_dead: String in ["skeleton", "archer"]:
		var newcomers := slain.filter(func(one: Array) -> bool: return one[1] == (kind_of_dead == "archer")).slice(0, MOST_DEAD)
		var old: Array = dead[kind_of_dead]
		old.sort_custom(func(a: HeroHelper, b: HeroHelper) -> bool: return a.life - a._age > b.life - b._age)
		while old.size() + newcomers.size() > MOST_DEAD:
			old.pop_back().dismiss()
			standing -= 1
		for one: Array in newcomers:
			spawn(master, one[0], kind_of_dead)
			standing += 1
	while standing + dead["ghost"].size() > MOST_DEAD and not dead["ghost"].is_empty():
		dead["ghost"].pop_back().dismiss()
	AudioManager.play("raise")

## Ghosts are gone at once, skeletons fall apart.
func dismiss() -> void:
	if is_skeleton():
		life = minf(life, _age + RISE)
		remove_from_group("helpers")
	else:
		queue_free()

func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= life or not is_instance_valid(hero) or hero.is_dead:
		queue_free()
		return
	_safe -= delta
	if _broken >= 0.0:
		_broken += delta
		queue_redraw()
		if _broken >= SHATTER:
			queue_free()
		return
	_wait -= delta
	var me: Dictionary = KINDS[kind]
	var foe := hero.nearest_foe(global_position, SIGHT)
	if foe and kind != "shade" and foe.global_position.distance_to(hero.global_position) > SIGHT * 1.3:
		foe = null
	var moved := Vector2.ZERO
	if kind != "shade" and not (is_skeleton() and (_age < RISE or life - _age < RISE)):
		moved = _walk(foe, me, delta)
	if is_skeleton():
		_swing = minf(1.0, _swing + delta / 0.3)
		_steps += moved.length()
		_look(foe.global_position - global_position if foe else moved)
		_draw_bones(moved != Vector2.ZERO)
		if _age < RISE or life - _age < RISE:
			return
	else:
		_picture.self_modulate.a = minf(1.0, minf(_age * 6.0, (life - _age) * 2.0))
		if kind == "ghost":
			_picture.position.y = -3.0 + roundf(sin(_age * 5.0) * 1.5)
			if absf(moved.x) > 0.1:
				_picture.flip_h = moved.x < 0.0
	if foe == null or _wait > 0.0:
		return
	var way := foe.global_position - global_position
	match kind:
		"shade":
			_wait = me["rest"]
			hero.moves.throw_from(global_position, way, me["hits"])
		"archer":
			if way.length() < 165.0 and _free(global_position, foe.global_position):
				_wait = me["rest"]
				_swing = 0.0
				var arrow := hero.moves.throw_from(global_position, way, me["hits"])
				arrow.glow = Color.TRANSPARENT # Not a bolt of his master's
				arrow.tint = Color(0.86, 0.95, 0.80)
				AudioManager.play("bow", -7.0)
		_:
			if way.length() < 24.0:
				_wait = me["rest"]
				_swing = 0.0
				hero.strike(foe, me["hits"])

## Goes after the foe, or stays with his master. Skeletons cannot walk through walls.
func _walk(foe: EnemyBase, me: Dictionary, delta: float) -> Vector2:
	var goal := foe.global_position if foe else hero.global_position + Vector2.from_angle(get_index() * 2.1) * 26.0
	var way := goal - global_position
	var near: float = me["near"] if foe else 6.0
	var step := way.normalized() * minf(float(me["pace"]) * delta, way.length())
	if kind == "archer" and foe and way.length() < near - 30.0:
		step = -step * 0.7 # Keeps out of the fray
	elif way.length() <= near and (kind != "archer" or foe == null or _free(global_position, goal)):
		step = Vector2.ZERO
	if not is_skeleton():
		global_position += step
		return step
	# Each way by itself, so that he slides along a wall
	var before := global_position
	for part: Vector2 in [Vector2(step.x, 0), Vector2(0, step.y)]:
		if part != Vector2.ZERO and _free(global_position, global_position + part + part.normalized() * 5.0):
			global_position += part
	# Left behind: he sinks into the earth there, and comes up beside his master
	var far := hero.global_position.distance_to(global_position)
	_lost = _lost + delta if far > 260.0 or (far > 60.0 and global_position == before and step != Vector2.ZERO) else 0.0
	if _lost > 1.2:
		_lost = 0.0
		life += _restart()
	return global_position - before

func _restart() -> float:
	global_position = hero.global_position + Vector2.from_angle(get_index() * 2.1) * 14.0
	SplashRing.spawn(hero.get_parent(), global_position, 14.0, Color(0.35, 0.75, 0.45))
	var spent := _age
	_age = 0.0
	return -spent # So that he leaves when he would have

func _free(from: Vector2, to: Vector2) -> bool:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, 1)).is_empty()

func _look(way: Vector2) -> void:
	if way.length() < 0.1:
		return
	_view = "" if absf(way.x) >= absf(way.y) * 0.8 else ("_down" if way.y > 0.0 else "_up")
	if _view == "":
		_picture.flip_h = way.x < 0.0
	else:
		_picture.flip_h = false

func _draw() -> void:
	if is_skeleton():
		if _broken >= 0.0:
			var part := _broken / SHATTER
			for i in 9:
				var at := Vector2.from_angle(TAU * i / 9.0 + i * i) * (4.0 + 15.0 * part * (0.6 + 0.1 * (i % 5)))
				at.y = at.y * 0.5 + 6.0 - sin(part * PI) * (6.0 + i % 4 * 3.0)
				var bone := Rect2(at.round(), Vector2(4, 2) if i % 2 == int(part * 4.0) % 2 else Vector2(2, 4))
				draw_rect(bone.grow(1.0), Color(0, 0, 0, 1.0 - part))
				draw_rect(bone, Color(0.88, 0.89, 0.8, 1.0 - part))
			return
		draw_set_transform(Vector2(0, 8), 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 6.0, Color(0, 0, 0, 0.4))
		draw_set_transform(Vector2.ZERO)
		if hp < max_hp: # Only once he has been hurt
			draw_rect(Rect2(-8, -16, 16, 3), Color(0, 0, 0, 0.8))
			draw_rect(Rect2(-7, -15, roundf(14.0 * hp / max_hp), 1), Color(0.45, 0.95, 0.5))

func _draw_bones(walks := false) -> void:
	_picture.texture = load(BONES + (["walk_a", "walk_b"][int(_steps / 9.0) % 2] if walks else "stand") + _view + ".png")
	var tall := _picture.texture.get_height()
	# Out of the ground head first, and back the same way
	var shown := roundf(tall * clampf(minf(_age, life - _age) / RISE, 0.0, 1.0))
	_picture.region_rect = Rect2(0, 0, _picture.texture.get_width(), shown)
	_picture.position = Vector2(-_picture.texture.get_width() / 2.0, 9.0 - shown)
	var side := -1.0 if _picture.flip_h else 1.0
	_arm.visible = shown == tall
	_arm.z_index = -1 if _view == "_up" else 0
	_arm.flip_h = _picture.flip_h
	_arm.position = Vector2(6.0 * side, 2.0) if _view == "" else Vector2(7.0 if _view == "_down" else -7.0, 2.0)
	_arm.rotation = 0.0
	if _swing < 1.0:
		if kind == "archer":
			_arm.position.x -= side * (2.0 if _swing < 0.5 else 1.0)
		else: # Down and forward, in steps of 45 degrees
			_arm.rotation = side * snappedf(_swing * 2.2, PI / 4.0)
			_arm.position += {"": Vector2(3 * side, 1), "_down": Vector2(-2, 4), "_up": Vector2(2, -4)}[_view]
