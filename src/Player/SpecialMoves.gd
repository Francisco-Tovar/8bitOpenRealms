extends Node2D
class_name SpecialMoves
## The special move of every job (Job "special"), and what the top talents make of it (TalentBook).
## `power` and `size` grow with the talents. `hit` numbers are multiples of a plain hit.

const CYCLONE_TICK := 0.3
const CYCLONE_MAX := 4
const WARD_TIME := 4.0
const BANNER_TIME := 8.0
const BANNER_BONUS := 0.50

var hero: PlayerBase
var cyclone_time := 0.0
var cyclone_strength := 0
var ward_time := 0.0
var banner_time := 0.0 # Above zero while he stands near his banner
var tempest_time := 0.0
var _cyclone_power := 1.0
var _cyclone_wait := 0.0
var _tempest_wait := 0.0
var _tempest_power := 1.0
var _spin := 0.0
var _banner: SpellZone

func perform(id: String, power: float, size: float) -> void:
	await call(id, power, size)

func _gone() -> bool:
	return not is_inside_tree() or hero.is_dead

func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _physics_process(delta: float) -> void:
	ward_time = maxf(0.0, ward_time - delta)
	banner_time = maxf(0.0, banner_time - delta)
	if cyclone_time > 0.0:
		cyclone_time -= delta
		_cyclone_wait -= delta
		_spin += delta * (11.0 + cyclone_strength * 2.0)
		if _cyclone_wait <= 0.0:
			_cyclone_wait = CYCLONE_TICK
			hero._deal_aoe_damage(hero.global_position, cyclone_radius(), hero.base_melee_damage, 0.0, 0.11 * _cyclone_power * (1.0 + 0.30 * (cyclone_strength - 1)))
		if cyclone_time <= 0.0:
			cyclone_strength = 0
	if tempest_time > 0.0:
		tempest_time -= delta
		_tempest_wait -= delta
		if _tempest_wait <= 0.0:
			_tempest_wait = 0.35
			var near := hero.foes_near(hero.global_position, 170.0)
			if not near.is_empty():
				var foe: Node2D = near.pick_random()
				LightningArc.spawn(hero.get_parent(), foe.global_position + Vector2(randf_range(-20.0, 20.0), -110.0), foe.global_position, hero.bolt_color())
				AudioManager.play_at("hit", foe.global_position)
				hero.strike(foe, 0.45 * _tempest_power)
	queue_redraw()

func cyclone_radius() -> float:
	return (38.0 + 6.0 * cyclone_strength) * hero.slash_reach_mult

func _draw() -> void:
	if cyclone_time > 0.0:
		var fade := minf(1.0, cyclone_time * 3.0)
		var wide := cyclone_radius() - 4.0
		for blade in 2 + cyclone_strength / 2:
			var at := _spin + TAU * blade / (2 + cyclone_strength / 2)
			for i in 10: # A trail that thins out behind the blade
				var from := at - i * 0.15
				draw_arc(Vector2(0, 2), wide, from - 0.16, from, 4, Color(1.0, 0.88 - i * 0.045, 0.5 - i * 0.03, (0.8 - i * 0.075) * fade), 9.0 - i * 0.8)
				draw_arc(Vector2(0, 2), wide + 4.0, from - 0.16, from, 4, Color(1.0, 1.0, 0.9, (0.7 - i * 0.07) * fade), 1.5)
			if hero.avatar: # His own weapon, flying ahead of it
				var steel := hero.avatar.weapon_sprite.texture
				draw_set_transform((Vector2.from_angle(at) * wide + Vector2(0, 2)).round(), snappedf(at + PI / 3.0, PI / 4.0))
				draw_texture(steel, -(steel.get_size() / 2.0).floor(), Color(hero.avatar.weapon_sprite.modulate * 1.3, fade))
				draw_set_transform(Vector2.ZERO)
	if ward_time > 0.0:
		var fade := minf(1.0, ward_time * 2.0)
		draw_circle(Vector2(0, -1), 17.0, Color(0.45, 0.68, 1.0, 0.13 * fade))
		for i in 6:
			var from := TAU * i / 6.0 + ward_time
			draw_arc(Vector2(0, -1), 17.0, from, from + 0.7, 6, Color(0.65, 0.82, 1.0, 0.85 * fade), 2.0)

## --- Warrior ---

func whirlwind(power: float, size: float) -> void:
	power *= 1.7
	var radius := 44.0 * hero.slash_reach_mult * size
	if hero.avatar:
		hero.avatar.play_whirlwind(0.36)
	AudioManager.play("whirlwind")
	if hero.talents.fx("aegis") > 0.0:
		ward_time = WARD_TIME
		sweep_shots(radius * 1.8)
	if hero.talents.fx("banner") > 0.0:
		_plant_banner()
	# Two full turns in 0.36s
	hero.trigger_ring_fx(radius, Color(1.0, 0.80, 0.24))
	hero._deal_aoe_damage(hero.global_position, radius, hero.base_melee_damage, 130.0, power)
	hero.apply_screenshake(4.5, 0.15)
	await _pause(0.18)
	if _gone():
		return
	hero.trigger_ring_fx(radius * 1.08, Color(1.0, 0.62, 0.18))
	hero._deal_aoe_damage(hero.global_position, radius * 1.05, hero.base_melee_damage, 170.0, power)
	await _pause(0.16)
	if not _gone() and hero.talents.fx("cyclone") > 0.0:
		cyclone_strength = mini(cyclone_strength + 1, CYCLONE_MAX)
		cyclone_time = 2.0 + 0.5 * cyclone_strength
		_cyclone_power = power

func sweep_shots(radius: float) -> void:
	for i in range(BulletManager.bullets.size() - 1, -1, -1):
		var b := BulletManager.bullets[i]
		if not b.is_player_bullet and b.pos.distance_to(hero.global_position) <= radius:
			BulletManager.bullets.remove_at(i)

func _plant_banner() -> void:
	if is_instance_valid(_banner):
		_banner.queue_free()
	AudioManager.play("guard")
	_banner = SpellZone.spawn(hero.get_parent(), hero.global_position + Vector2(-15 if hero.facing.x >= 0.0 else 12, 3), "banner", 80.0, BANNER_TIME, func(zone: SpellZone) -> void:
		if is_instance_valid(hero) and hero.global_position.distance_to(zone.global_position) <= zone.radius:
			banner_time = SpellZone.TICK * 1.5
			hero.mend(hero.max_hp * 0.03 * SpellZone.TICK))

## --- Druid ---

func volley(power: float, _size: float) -> void:
	var aim := hero.aim_point() - hero.global_position
	hero._face(aim)
	if hero.avatar:
		hero.avatar.play_shot(0.4, 0.4)
		hero.avatar.aim_at(aim)
	await _pause(0.16)
	if _gone():
		return
	AudioManager.play("bow", 3.0)
	var weapon := _shot(0.75 * power, 3)
	if hero.talents.fx("roots") > 0.0:
		weapon["hold"] = 1.5
		for i in 22: # All around, besides the fan in front
			hero._send_shot(aim.rotated(deg_to_rad(44.0 + 13.0 * i)), weapon)
	for i in 9:
		hero._send_shot(aim.rotated(deg_to_rad(-32.0 + 8.0 * i)), weapon)
	if hero.talents.fx("thorn_rain") > 0.0:
		SpellZone.spawn(hero.get_parent(), hero.global_position + aim.limit_length(200.0), "thorns", 50.0, 3.0, func(zone: SpellZone) -> void:
			if is_instance_valid(hero):
				hero._deal_aoe_damage(zone.global_position, zone.radius, hero.base_melee_damage, 0.0, 0.42 * power))
	hero._kick_camera(aim.angle() + PI, 4.0)
	await _pause(0.2)

## The weapon he holds, or bare hands turned into a shot, hitting `power` times as hard.
func _shot(power: float, pierce: int) -> Dictionary:
	var weapon := WeaponClass.of(hero.inventory.equipment[0]).duplicate(true)
	if not weapon.has("ranged"):
		weapon["ranged"] = {"range": 160.0, "speed": 260.0}
	weapon["damage"] = float(weapon["damage"]) * power
	weapon["ranged"]["pierce"] = pierce
	weapon["special"] = true
	return weapon

## --- Assassin ---

## He comes out behind whoever is closest to where he aims, or else whoever stands in his way, and that
## one alone takes the blade in the back. Only the Fan of Knives reaches those around him.
func shadowstep(power: float, size: float) -> void:
	var start := hero.global_position
	var leap := (hero.aim_point() - start).limit_length(120.0 * size)
	var victim := hero.nearest_foe(start + leap, 46.0)
	if victim == null:
		for foe in hero.foes_near(start, leap.length()):
			var beside := Geometry2D.get_closest_point_to_segment(foe.global_position, start, start + leap)
			if beside.distance_to(foe.global_position) < 24.0 and (victim == null or start.distance_to(foe.global_position) > start.distance_to(victim.global_position)):
				victim = foe
	if victim:
		leap = victim.global_position - start
		leap += leap.normalized() * 18.0
	hero._face(leap)
	hero.iframe_timer = maxf(hero.iframe_timer, 0.45)
	AudioManager.play("whirlwind", -4.0)
	if hero.avatar:
		hero.avatar.play_vanish()
	if hero.talents.fx("shade") > 0.0:
		HeroHelper.spawn(hero, start, "shade")
	var mask := hero.collision_mask
	hero.collision_mask &= ~PlayerBase.ENEMY_LAYER # Through the foe, but walls stop him
	for i in 8:
		if hero.move_and_collide(leap / 8.0):
			break
		if hero.avatar:
			hero.avatar.leave_ghost()
	hero.collision_mask = mask
	await _pause(0.06)
	if _gone():
		return
	# Something else may have killed the one he went for, and then there is nothing left of it to hold on to
	if not is_instance_valid(victim) or victim.is_dead or victim.global_position.distance_to(hero.global_position) >= 60.0:
		victim = hero.nearest_foe(hero.global_position, 40.0)
	var fan := hero.talents.fx("knife_fan") > 0.0
	var way := victim.global_position - hero.global_position if victim else hero.facing
	hero._face(way)
	if hero.avatar:
		if fan:
			hero.avatar.play_whirlwind(0.2)
		else:
			hero.avatar.play_swing(2, atan2(way.y, maxf(0.001, absf(way.x))), 0.22)
	AudioManager.play("hit_heavy")
	var slain := hero.slain_count
	if victim:
		if hero.avatar:
			hero.avatar.play_hit_impact(victim.global_position, true)
		hero.strike(victim, 3.5 * power, true)
	if fan:
		hero.trigger_ring_fx(38.0 * size, Color(0.85, 0.16, 0.24))
		hero._deal_aoe_damage(hero.global_position, 40.0 * size, hero.base_melee_damage, 60.0, 2.0 * power, victim)
		for i in 14:
			throw_from(hero.global_position, Vector2.from_angle(TAU * i / 14.0), 0.8)
	if hero.talents.fx("red_harvest") > 0.0 and hero.slain_count > slain:
		hero.add_to_bar(hero.special_paid)
		hero.whirlwind_cooldown_timer = 0.0
		StatBus.spawn_text.emit(hero.global_position, "RED HARVEST", Color(0.95, 0.25, 0.3), true)
	hero.apply_screenshake(3.5, 0.12)
	await _pause(0.18)

func throw_from(at: Vector2, dir: Vector2, share: float) -> BulletManager.Bullet:
	return hero._send_shot(dir, _shot(share, 0), false, at)

## --- Barbarian ---

func earthshaker(power: float, size: float) -> void:
	if hero.talents.fx("leap") > 0.0:
		await _pounce()
	else:
		if hero.avatar:
			hero.avatar.play_swing(2, 0.4, 0.55)
		await _pause(0.30)
	if _gone():
		return
	if hero.avatar:
		hero.avatar.play_ground_slam(true)
	AudioManager.play("slam", 3.0)
	_quake(66.0 * size, 5.0 * power, 320.0)
	hero.apply_screenshake(9.0, 0.28)
	hero._freeze_frame(0.07)
	if hero.talents.fx("aftershock") > 0.0:
		var at := hero.global_position
		for wave in 2:
			await _pause(0.22)
			if _gone():
				return
			AudioManager.play("slam", -2.0)
			_quake((98.0 + 34.0 * wave) * size, 1.4 * power, 160.0, at, 1.0)
			hero.apply_screenshake(5.0, 0.16)
	await _pause(0.25)

func _quake(radius: float, hit: float, push: float, at := hero.global_position, hold := 0.0) -> void:
	hero.trigger_ring_fx(radius, Color(1.0, 0.62, 0.28))
	hero._deal_aoe_damage(at, radius, hero.base_melee_damage, push, hit)
	if hold > 0.0:
		for foe: EnemyBase in hero.foes_near(at, radius):
			foe.hold(hold, "stun")

func _pounce() -> void:
	var leap := (hero.aim_point() - hero.global_position).limit_length(150.0)
	var steps := 18
	hero._face(leap)
	hero.iframe_timer = maxf(hero.iframe_timer, 0.55)
	AudioManager.play("roll")
	if hero.avatar:
		hero.avatar.play_swing(2, 0.4, 0.5)
	var mask := hero.collision_mask
	hero.collision_mask &= ~PlayerBase.ENEMY_LAYER
	for i in steps:
		hero.move_and_collide(leap / steps)
		if hero.avatar:
			hero.avatar.position.y = -1.0 - roundf(sin(PI * (i + 1) / steps) * 22.0)
		await get_tree().physics_frame
		if _gone():
			return
	hero.collision_mask = mask
	if hero.avatar:
		hero.avatar.position.y = -1.0

## --- Necromancer ---

func harvest(power: float, size: float) -> void:
	var radius := 62.0 * size
	if hero.avatar:
		hero.avatar.play_shot(0.45, 0.5)
		hero.avatar.aim_at(hero.look_dir)
	hero.trigger_ring_fx(radius, Color(0.4, 0.95, 0.5))
	await _pause(0.16)
	if _gone():
		return
	AudioManager.play("cast", 3.0)
	var at := hero.global_position
	var torn := hero.foes_near(at, radius).map(func(foe: Node2D) -> Vector2: return foe.global_position)
	var slain := [] # [where, whether the hit was critical]
	var note := func(where: Vector2, by_crit: bool) -> void: slain.append([where, by_crit])
	hero.foe_slain.connect(note)
	hero._deal_aoe_damage(at, radius, hero.base_melee_damage, -70.0, 1.6 * power)
	hero.foe_slain.disconnect(note)
	if not torn.is_empty():
		hero.heal(hero.max_hp * 0.045 * mini(torn.size(), 6))
	if hero.talents.fx("seeking_souls") > 0.0:
		for i in clampi(torn.size(), 2, 8):
			var from: Vector2 = torn[i] if i < torn.size() else at
			var soul := hero._send_shot(Vector2.from_angle(-PI / 2.0 + randf_range(-0.9, 0.9)), _shot(0.55 * power, 0), false, from + Vector2(0, -14))
			soul.homing = 7.0
			soul.lifespan = 2.2
			soul.ghostly = true
			soul.velocity *= 0.75
	if hero.talents.fx("raise_dead") > 0.0:
		HeroHelper.raise(hero, slain, torn)
	if hero.talents.fx("plague") > 0.0:
		SpellZone.spawn(hero.get_parent(), at, "plague", radius * 1.1, 5.0, func(zone: SpellZone) -> void:
			if is_instance_valid(hero):
				hero._deal_aoe_damage(zone.global_position, zone.radius, hero.base_melee_damage, 0.0, 0.21 * power)
				for foe: EnemyBase in hero.foes_near(zone.global_position, zone.radius):
					foe.chill(0.5, 0.6, Color(0.6, 1.0, 0.4)))
	hero.apply_screenshake(4.0, 0.18)
	await _pause(0.2)

## --- Sorceress ---

func starburst(power: float, size: float) -> void:
	if hero.avatar:
		hero.avatar.play_shot(0.4, 0.4)
		hero.avatar.aim_at(Vector2.UP)
	await _pause(0.14)
	if _gone():
		return
	AudioManager.play("cast", 4.0)
	if hero.talents.fx("deep_freeze") > 0.0:
		var radius := 90.0 * size
		hero.trigger_ring_fx(radius, Color(0.55, 0.9, 1.0))
		hero._deal_aoe_damage(hero.global_position, radius, hero.base_melee_damage, 0.0, 3.8 * power)
		for foe: EnemyBase in hero.foes_near(hero.global_position, radius):
			foe.hold(2.0, "ice")
	else:
		var weapon := _shot(0.85 * power, 2)
		weapon["ranged"]["range"] = float(weapon["ranged"]["range"]) * size
		for i in 16:
			hero._send_shot(Vector2.from_angle(TAU * i / 16.0), weapon)
		hero.trigger_ring_fx(40.0, hero.bolt_color())
	if hero.talents.fx("tempest") > 0.0:
		tempest_time = 4.0
		_tempest_power = power
	hero.apply_screenshake(5.0, 0.18)
	await _pause(0.2)
