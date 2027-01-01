extends EnemyBase
class_name Bat

## Flutters around somebody, just out of reach, and swoops down on him every now and then. Quick and frail.

enum {FLUTTER, RISE, SWOOP}

const RING := 60.0 # How far away it keeps
const RISE_TIME := 0.5
const SWOOP_TIME := 0.62
const SWOOP_SPEED := 235.0
const HEIGHT := 11.0

var _state := FLUTTER
var _left := 0.0
var _dir := Vector2.RIGHT
var _bitten := false
var _side := 1.0 # Which way around it flies
var _age := randf() * 9.0
var _height := HEIGHT

func _ready() -> void:
	speed = 92.0
	hp = 65.0
	max_hp = 65.0
	fire_rate = 2.3
	fire_timer = randf_range(0.6, 2.0)
	stopping_dist = 0.0 # It never stands still
	exp_reward = 9.0
	separation_weight = 1.2
	_side = 1.0 if randf() < 0.5 else -1.0
	super._ready()
	$AnimatedSprite2D.frame = randi() % 4

func _physics_process(delta: float) -> void:
	_age += delta
	var goal := HEIGHT + sin(_age * 5.0) * 2.0
	if _state == RISE:
		goal = HEIGHT + 8.0
	elif _state == SWOOP:
		goal = 3.0
	_height = lerpf(_height, goal, minf(1.0, delta * 9.0))
	$AnimatedSprite2D.position.y = -roundf(_height)
	if _hold_time > 0.0:
		_interrupt()
	if _state == FLUTTER or is_dead or _hold_time > 0.0 or _stagger_timer > 0.0 or not is_instance_valid(player_ref):
		if _state != FLUTTER and not is_dead:
			_enter(FLUTTER)
		super._physics_process(delta)
		if _hold_time <= 0.0 and velocity.length() > 5.0:
			_look(velocity)
		return
	_suffer(delta)
	if is_dead:
		return
	_left -= delta
	if _state == RISE:
		velocity = velocity.lerp(-_dir * 30.0, minf(1.0, delta * 8.0))
		_look(_dir)
		if _left <= 0.0:
			_enter(SWOOP)
	else:
		velocity = _dir * SWOOP_SPEED * (1.0 - _slow_by)
		_bite()
		if _left <= 0.0:
			_enter(FLUTTER)
	move_and_slide()

func _enter(state: int) -> void:
	if state != SWOOP:
		_drop_cast()
	_state = state
	_left = [0.0, RISE_TIME, SWOOP_TIME][state]
	$AnimatedSprite2D.speed_scale = [1.0, 1.7, 0.6][state]
	collision_mask = 1
	if state == RISE:
		_dir = global_position.direction_to(target().global_position)
		var way := Telegraph.lane(_dir, _room(_dir, SWOOP_SPEED * SWOOP_TIME), 20.0)
		way.time = RISE_TIME
		way.strength = 0.5
		way.linger = 0.4
		_cast = lay(way, global_position)
		AudioManager.play_at("screech", global_position)
	elif state == SWOOP:
		_bitten = false
	else:
		fire_timer = fire_rate * randf_range(0.8, 1.25)
		_side = -_side

func _interrupt() -> void:
	super()
	if _state == RISE and not is_casting():
		_enter(FLUTTER)

func _bite() -> void:
	var victim := target()
	if _bitten or global_position.distance_squared_to(victim.global_position) > 225.0:
		return
	_bitten = true
	var damage := randf_range(24.0, 28.0) * damage_multiplier
	if victim is PlayerBase:
		victim.take_damage(damage, global_position, true, self)
	else:
		victim.take_damage(damage, global_position)
	AudioManager.play_at("claw", global_position)

func _fire_pattern() -> void:
	if global_position.distance_to(target().global_position) > 130.0:
		fire_timer = 0.3
		return
	_enter(RISE)

## Around him, and never in a straight line.
func _way(to_goal: Vector2, dist: float) -> Vector2:
	var around := to_goal.normalized().orthogonal() * _side
	var off := clampf((dist - RING) / 30.0, -1.0, 1.0)
	return (to_goal.normalized() * off + around * (1.0 - absf(off) * 0.7)).rotated(sin(_age * 3.1) * 0.6).normalized()

func _look(way: Vector2) -> void:
	var view := "down" if way.y > 0.0 else "up"
	if absf(way.x) > absf(way.y):
		view = "right" if way.x > 0.0 else "left"
	var sprite := $AnimatedSprite2D
	if sprite.animation != StringName("walk_" + view):
		var at: int = sprite.frame
		sprite.play("walk_" + view)
		sprite.frame = at # Keeps the wings beating when it turns
	elif not sprite.is_playing():
		sprite.play()
