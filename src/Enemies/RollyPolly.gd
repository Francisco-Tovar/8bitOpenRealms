extends EnemyBase
class_name RollyPolly

## Trundles along until it has a clear run at somebody. Then it curls up, and comes rolling. Its shell takes
## off half of every blow while it is curled up. If it hits a wall, or a raised shield, it lands on its back,
## and is easy prey until it is up again.

enum {WALK, CURL, ROLL, DAZED}

const CURL_TIME := 0.6
const ROLL_TIME := 1.2
const ROLL_SPEED := 215.0
const DAZED_TIME := 1.7
const RUN_UP := 165.0 # How far away it starts to roll

var _state := WALK
var _left := 0.0 # Seconds left in this state
var _dir := Vector2.RIGHT
var _run_over: Array = [] # Nobody is hit twice by one roll
var _facing := "down"

func _ready() -> void:
	speed = 36.0
	hp = 120.0
	max_hp = 120.0
	fire_rate = 2.6
	fire_timer = randf_range(0.3, 1.5)
	stopping_dist = 24.0
	exp_reward = 11.0
	gore = Color("6b6a86")
	super._ready()

func _physics_process(delta: float) -> void:
	if _hold_time > 0.0:
		_interrupt()
	if _state == WALK or is_dead or _hold_time > 0.0 or not is_instance_valid(player_ref):
		if _state != WALK and not is_dead:
			_enter(WALK)
		super._physics_process(delta)
		_look()
		return
	_suffer(delta)
	if is_dead:
		return
	_left -= delta
	match _state:
		CURL:
			velocity = velocity.lerp(Vector2.ZERO, minf(1.0, delta * 10.0))
			$AnimatedSprite2D.offset.x = randf_range(-1.0, 1.0)
			if _left <= 0.0:
				_enter(ROLL)
		ROLL:
			velocity = _dir * ROLL_SPEED * (1.0 - _slow_by)
			_bowl_over()
			if _state == ROLL and _left <= 0.0:
				_enter(WALK)
		DAZED:
			velocity = velocity.lerp(Vector2.ZERO, minf(1.0, delta * 5.0))
			if _left <= 0.0:
				_enter(WALK)
	move_and_slide()
	if _state == ROLL:
		for i in get_slide_collision_count():
			if get_slide_collision(i).get_normal().dot(_dir) < -0.5:
				AudioManager.play_at("thud", global_position)
				_dir = _dir.bounce(get_slide_collision(i).get_normal())
				_enter(DAZED)
				break

func _enter(state: int) -> void:
	if state != ROLL:
		_drop_cast()
	_state = state
	_left = [0.0, CURL_TIME, ROLL_TIME, DAZED_TIME][state]
	takes = [1.0, 0.5, 0.5, 1.5][state]
	collision_mask = 1 if state == ROLL else 7 # Nothing but a wall stops it
	var sprite := $AnimatedSprite2D
	sprite.offset.x = 0.0
	match state:
		CURL:
			_dir = global_position.direction_to(target().global_position)
			var run := Telegraph.lane(_dir, _room(_dir, ROLL_SPEED * ROLL_TIME), 26.0)
			run.time = CURL_TIME
			run.strength = 0.6
			run.linger = 0.7
			_cast = lay(run, global_position)
			sprite.play("roll")
			sprite.pause()
			AudioManager.play_at("curl", global_position)
		ROLL:
			_run_over.clear()
			sprite.play("roll" if _dir.x >= 0.0 else "roll_back")
			AudioManager.play_at("rumble", global_position)
		DAZED:
			velocity = _dir * 90.0
			sprite.play("dazed")
		WALK:
			fire_timer = fire_rate * randf_range(0.8, 1.2)

func _bowl_over() -> void:
	var victims: Array = get_tree().get_nodes_in_group("helpers").filter(func(h: HeroHelper) -> bool: return h.can_be_hit())
	victims.append(player_ref)
	for victim: Node2D in victims:
		if victim in _run_over or global_position.distance_squared_to(victim.global_position) > 289.0:
			continue
		_run_over.append(victim)
		var damage := randf_range(37.0, 43.0) * damage_multiplier
		if victim is PlayerBase:
			var stopped: bool = victim.is_guarding_against(global_position)
			victim.take_damage(damage, global_position, true, self)
			if stopped:
				_dir = -_dir
				_enter(DAZED)
				return
		else:
			victim.take_damage(damage, global_position)
	for thing: Node2D in get_tree().get_nodes_in_group("destructible"):
		if global_position.distance_squared_to(thing.global_position) < 256.0:
			thing.take_damage(1000000.0)

func _interrupt() -> void:
	super()
	if _state == CURL and not is_casting():
		_enter(WALK)

## Rolling, it cannot be pushed aside.
func knockback(dir: Vector2, force: float, stagger := 0.1) -> void:
	if _state in [WALK, CURL]:
		super(dir, force, stagger)
	elif _state == DAZED:
		velocity = dir.normalized() * force

func _fire_pattern() -> void:
	var goal := target().global_position
	if global_position.distance_to(goal) > RUN_UP:
		fire_timer = 0.3
		return
	var ray := PhysicsRayQueryParameters2D.create(global_position, goal, 1)
	if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		fire_timer = 0.4
		return
	_enter(CURL)

func _look() -> void:
	if _state != WALK:
		return
	if velocity.length() > 5.0:
		if absf(velocity.x) > absf(velocity.y):
			_facing = "right" if velocity.x > 0.0 else "left"
		else:
			_facing = "down" if velocity.y > 0.0 else "up"
	var sprite := $AnimatedSprite2D
	if velocity.length() < 5.0 and sprite.animation == StringName("walk_" + _facing):
		sprite.pause()
	else:
		sprite.play("walk_" + _facing)
