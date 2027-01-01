extends Node2D
class_name Telegraph

## Shaded ground that shows where a blow is about to land. It fills up from where the blow comes from; once
## it is full, whoever stands in it is hit. It stays where it was laid out: who moves in time gets away.
## Red ground always means this, and nothing else does.

enum {CIRCLE, RING, CONE, LANE}

const BURST := 0.22 # How long it flares once it has struck
const BODY := 3.0 # So much of somebody has to be in it
const RAYS := 96 # As many as in the shader
const WALL := 5.0 # It laps this far up a wall
const SHADER := preload("res://src/Shaders/Telegraph.gdshader")

var shape := CIRCLE
var dir := Vector2.RIGHT
var reach := 40.0 # Radius, or length of a lane
var other := 0.0 # Hole of a ring, half the angle of a cone, half the width of a lane
var time := 0.8 # Seconds to get out of it
var damage := 0.0 # Zero: only a warning, the foe himself does the hitting
var strength := 1.0 # Small foes draw it fainter, so that the big ones stand out
var linger := BURST # How long it takes to fade afterwards
var sound := "slam"
var shake := 0.0
var by: EnemyBase = null

var _sight := PackedFloat32Array() # How far it reaches in every direction before there is a wall
var _age := 0.0
var _struck := false
var _gone := -1.0 # Called off: seconds since

signal struck

static func circle(radius: float) -> Telegraph:
	return _make(CIRCLE, Vector2.RIGHT, radius, 0.0)

static func ring(hole: float, radius: float) -> Telegraph:
	return _make(RING, Vector2.RIGHT, radius, hole)

static func cone(toward: Vector2, radius: float, degrees: float) -> Telegraph:
	return _make(CONE, toward.normalized(), radius, deg_to_rad(degrees) * 0.5)

static func lane(toward: Vector2, length: float, width: float) -> Telegraph:
	return _make(LANE, toward.normalized(), length, width * 0.5)

static func _make(what: int, toward: Vector2, size: float, second: float) -> Telegraph:
	var zone := Telegraph.new()
	zone.shape = what
	zone.dir = toward if toward != Vector2.ZERO else Vector2.RIGHT
	zone.reach = size
	zone.other = second
	return zone

func _ready() -> void:
	add_to_group("telegraphs")
	z_index = -4 # On the ground, under everyone's feet
	var look := ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter("shape", shape)
	look.set_shader_parameter("dir", dir)
	look.set_shader_parameter("reach", reach)
	look.set_shader_parameter("other", other)
	material = look
	_sight.resize(RAYS)
	_sight.fill(10000.0)
	_show()

## It does not go through walls. Call this once it is in its place.
func look_around() -> void:
	var space := get_world_2d().direct_space_state
	var most := _size()
	for i in RAYS:
		var ray := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2.from_angle(TAU * i / RAYS) * most, 1)
		var wall := space.intersect_ray(ray)
		if not wall.is_empty():
			_sight[i] = global_position.distance_to(wall["position"]) + WALL
	material.set_shader_parameter("sight", _sight)

func _size() -> float:
	return (Vector2(reach, other).length() if shape == LANE else reach) + 3.0

## Whether somebody who stands there is struck.
func hits(place: Vector2) -> bool:
	if depth(place) >= BODY:
		return false
	var off := place - global_position
	var turn := fposmod(off.angle() / TAU, 1.0) * RAYS
	var ray := int(turn)
	return off.length() <= lerpf(_sight[ray % RAYS], _sight[(ray + 1) % RAYS], turn - ray)

func _draw() -> void:
	var size := _size()
	draw_rect(Rect2(-size, -size, size * 2.0, size * 2.0), Color.WHITE)

## How far a place is from its edge; below zero is inside.
func depth(place: Vector2) -> float:
	var p := (place - global_position).rotated(-dir.angle())
	match shape:
		LANE:
			return maxf(maxf(-p.x, p.x - reach), absf(p.y) - other)
		RING:
			return maxf(p.length() - reach, other - p.length())
		CONE:
			return maxf(p.length() - reach, Vector2(p.x, absf(p.y)).dot(Vector2(-sin(other), cos(other))))
	return p.length() - reach

func is_open() -> bool:
	return not _struck and _gone < 0.0

func left() -> float:
	return time - _age

## The foe was stopped, or died.
func call_off() -> void:
	if is_open():
		_gone = 0.0

func _physics_process(delta: float) -> void:
	if _gone >= 0.0:
		_gone += delta
		modulate.a = 1.0 - _gone / 0.15
		if _gone >= 0.15:
			queue_free()
		return
	_age += delta
	if not _struck:
		if not is_instance_valid(by) or by.is_dead:
			call_off()
			return
		if _age >= time:
			_struck = true
			_strike()
	elif _age >= time + linger:
		queue_free()
		return
	_show()

func _show() -> void:
	if _age == 0.0:
		material.set_shader_parameter("sight", _sight)
	material.set_shader_parameter("progress", clampf(_age / time, 0.0, 1.0))
	material.set_shader_parameter("burst", (_age - time) / BURST if _struck and damage > 0.0 else -1.0)
	material.set_shader_parameter("strength", strength * minf(1.0, _age / 0.08 + 0.3))
	if _struck and damage <= 0.0:
		modulate.a = 1.0 - (_age - time) / linger

func _strike() -> void:
	if damage > 0.0:
		AudioManager.play_at(sound, global_position)
		for victim: Node2D in victims(self):
			if hits(victim.global_position):
				if victim is PlayerBase:
					victim.take_damage(damage, by.global_position, true, by)
				else:
					victim.take_damage(damage, by.global_position)
		for thing: Node2D in get_tree().get_nodes_in_group("destructible"):
			if hits(thing.global_position):
				thing.take_damage(damage)
		if shake > 0.0 and is_instance_valid(by.player_ref) and by.player_ref.has_method("apply_screenshake"):
			by.player_ref.apply_screenshake(shake, 0.18)
	struck.emit()

## Everybody the foes can hurt.
static func victims(from: Node) -> Array:
	var all: Array = from.get_tree().get_nodes_in_group("helpers").filter(func(h: HeroHelper) -> bool: return h.can_be_hit())
	all.append_array(from.get_tree().get_nodes_in_group("player"))
	return all
