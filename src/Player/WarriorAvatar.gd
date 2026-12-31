extends Node2D
class_name WarriorAvatar
## Modular 16-bit live equipment paperdoll renderer for the Warrior class.
## Renders equipped Weapon, Shield, Helmet (or default golden hair), Chest Armor,
## Boots, Cape (for Talisman/Trinket/Rare+ Armor), and Arcane Trinket/Ring Mote
## in-world, in the Campfire Lobby, in the [I] Equipment Window, and in the HUD Portrait!

const MODULAR_DIR: String = "res://src/Assets/Characters/WARRIOR_MODULAR/"

static var _tex_cache: Dictionary = {}

class SlashSmearDrawer extends Node2D:
	var active: bool = false
	var is_cyclone: bool = false
	var angle_from: float = 0.0
	var angle_to: float = 0.0
	var progress: float = 0.0
	var smear_color: Color = Color(1.0, 0.90, 0.45, 0.85)
	var cyclone_phase: float = 0.0
	var outer_radius: float = 20.0

	func _draw() -> void:
		if not active:
			return
		var alpha: float = clampf(1.0 - pow(progress, 1.5), 0.0, 1.0)
		if alpha <= 0.01:
			return
		if is_cyclone:
			_draw_tapered_crescent(Vector2(0.0, 1.0), 20.5, 6.8, cyclone_phase, cyclone_phase + PI * 1.18, alpha * 0.94)
			_draw_tapered_crescent(Vector2(0.0, 1.0), 17.0, 5.0, cyclone_phase + PI, cyclone_phase + PI * 2.18, alpha * 0.80)
		else:
			# 3-stage anticipation -> explosive sweep -> settle curve matching weapon pivot
			var sweep_p: float = 0.0
			if progress >= 0.18:
				sweep_p = clampf((progress - 0.18) / 0.46, 0.0, 1.0)
			var head_ang: float = lerpf(angle_from, angle_to, 1.0 - pow(1.0 - sweep_p, 2.8))
			var tail_p: float = clampf((progress - 0.30) / 0.56, 0.0, 1.0)
			var tail_ang: float = lerpf(angle_from, angle_to, tail_p)
			if absf(head_ang - tail_ang) > 0.08:
				# 3-layer blade smear: wide outer aura + mid vivid crescent + bright white-hot leading edge
				_draw_tapered_crescent(Vector2(4.0, 1.0), outer_radius + 2.2, 9.2, tail_ang, head_ang, alpha * 0.36)
				_draw_tapered_crescent(Vector2(4.0, 1.0), outer_radius, 7.6, tail_ang, head_ang, alpha)
				# Spark dots trailing the blade tip
				for i in range(4):
					var s_frac: float = 0.20 + float(i) * 0.23
					var s_ang: float = lerpf(tail_ang, head_ang, s_frac)
					var s_r: float = outer_radius + sin(progress * 22.0 + float(i) * 2.1) * 2.6
					var s_pos: Vector2 = Vector2(4.0, 1.0) + Vector2(cos(s_ang), sin(s_ang)) * s_r
					var s_col: Color = Color(1.0, 0.96, 0.78, alpha * 0.9)
					draw_circle(s_pos, 1.2 - float(i) * 0.18, s_col)

	func _draw_tapered_crescent(center: Vector2, outer_r: float, max_thickness: float, ang_start: float, ang_end: float, alpha: float) -> void:
		var segs: int = 16
		var outer_pts: PackedVector2Array = PackedVector2Array()
		var inner_pts: PackedVector2Array = PackedVector2Array()
		var edge_pts: PackedVector2Array = PackedVector2Array()
		for i in range(segs + 1):
			var t: float = float(i) / float(segs)
			var a: float = lerpf(ang_start, ang_end, t)
			var dir: Vector2 = Vector2(cos(a), sin(a))
			# Taper sharply at tail (t=0), widest near leading blade edge (t~0.82), fine tip at t=1
			var width: float = max_thickness * sin(pow(t, 0.72) * PI)
			outer_pts.append(center + dir * outer_r)
			inner_pts.append(center + dir * maxf(2.0, outer_r - width))
			edge_pts.append(center + dir * (outer_r - width * 0.16))

		var poly: PackedVector2Array = PackedVector2Array()
		for p in outer_pts:
			poly.append(p)
		for i in range(inner_pts.size() - 1, -1, -1):
			poly.append(inner_pts[i])

		if poly.size() >= 3:
			var body_col: Color = smear_color
			body_col.a = 0.52 * alpha
			draw_colored_polygon(poly, body_col)
		var rim_col: Color = Color.WHITE.lerp(smear_color, 0.28)
		rim_col.a = 0.92 * alpha
		draw_polyline(edge_pts, rim_col, 1.8)

class MotionFXDrawer extends Node2D:
	var puffs: Array[Dictionary] = [] # {"pos": Vector2, "vel": Vector2, "r": float, "life": float, "max_life": float, "col": Color}
	var ghosts: Array[Dictionary] = [] # {"pos": Vector2, "r": float, "life": float, "max_life": float, "col": Color}

	func add_puff(p: Vector2, vel: Vector2, r: float, life: float, col: Color) -> void:
		if puffs.size() > 24:
			puffs.pop_front()
		puffs.append({"pos": p, "vel": vel, "r": r, "life": life, "max_life": life, "col": col})

	func add_ghost(p: Vector2, r: float, life: float, col: Color) -> void:
		if ghosts.size() > 10:
			ghosts.pop_front()
		ghosts.append({"pos": p, "r": r, "life": life, "max_life": life, "col": col})

	func step(delta: float) -> void:
		var dirty: bool = not puffs.is_empty() or not ghosts.is_empty()
		for i in range(puffs.size() - 1, -1, -1):
			var d: Dictionary = puffs[i]
			d["life"] = float(d["life"]) - delta
			d["pos"] = (d["pos"] as Vector2) + (d["vel"] as Vector2) * delta
			d["vel"] = (d["vel"] as Vector2) * maxf(0.0, 1.0 - delta * 5.0)
			if float(d["life"]) <= 0.0:
				puffs.remove_at(i)
		for i in range(ghosts.size() - 1, -1, -1):
			var g: Dictionary = ghosts[i]
			g["life"] = float(g["life"]) - delta
			if float(g["life"]) <= 0.0:
				ghosts.remove_at(i)
		if dirty:
			queue_redraw()

	func _draw() -> void:
		for g in ghosts:
			var t: float = clampf(float(g["life"]) / maxf(0.01, float(g["max_life"])), 0.0, 1.0)
			var c: Color = g["col"]
			c.a *= t * 0.48
			draw_circle(g["pos"] as Vector2, float(g["r"]) * (0.7 + 0.3 * t), c)
		for d in puffs:
			var t: float = clampf(float(d["life"]) / maxf(0.01, float(d["max_life"])), 0.0, 1.0)
			var c: Color = d["col"]
			c.a *= t * 0.65
			draw_circle(d["pos"] as Vector2, float(d["r"]) * (1.0 + (1.0 - t) * 0.9), c)

class HitSparkDrawer extends Node2D:
	var life: float = 0.0
	var max_life: float = 0.14
	var is_heavy: bool = false

	func trigger(heavy: bool) -> void:
		max_life = 0.18 if heavy else 0.12
		life = max_life
		is_heavy = heavy
		visible = true
		queue_redraw()

	func step(delta: float) -> void:
		if life <= 0.0:
			return
		life = maxf(0.0, life - delta)
		if life <= 0.0:
			visible = false
		queue_redraw()

	func _draw() -> void:
		if life <= 0.0:
			return
		var t: float = clampf(life / maxf(0.01, max_life), 0.0, 1.0)
		var r: float = (13.0 if is_heavy else 9.0) * (1.25 - t * 0.45)
		var c_gold := Color(1.0, 0.86, 0.30, t * 0.95)
		var c_white := Color(1.0, 1.0, 1.0, t)
		var w: float = 2.4 if is_heavy else 1.8
		draw_line(Vector2(-r, -r), Vector2(r, r), c_gold, w + 1.0)
		draw_line(Vector2(-r, r), Vector2(r, -r), c_gold, w + 1.0)
		draw_line(Vector2(-r * 0.8, 0.0), Vector2(r * 0.8, 0.0), c_white, w)
		draw_line(Vector2(0.0, -r * 0.8), Vector2(0.0, r * 0.8), c_white, w)

class WorldDustPuff extends Node2D:
	var vel: Vector2 = Vector2.ZERO
	var radius: float = 2.5
	var life: float = 0.28
	var max_life: float = 0.28
	var col: Color = Color(0.82, 0.74, 0.58, 0.8)

	func _process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		position += vel * delta
		vel *= maxf(0.0, 1.0 - delta * 5.0)
		queue_redraw()

	func _draw() -> void:
		var t: float = clampf(life / maxf(0.01, max_life), 0.0, 1.0)
		var c: Color = col
		c.a *= t * 0.7
		draw_circle(Vector2.ZERO, radius * (1.0 + (1.0 - t) * 0.9), c)

class WorldAfterimage extends Sprite2D:
	var life: float = 0.20
	var max_life: float = 0.20

	func _process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		var t: float = clampf(life / maxf(0.01, max_life), 0.0, 1.0)
		modulate.a = t * 0.52

# Ground-anchored rig for feet-pivoted squash/stretch & lean
var rig_root: Node2D
var rig_content: Node2D
var fx_drawer: MotionFXDrawer
var hit_spark: HitSparkDrawer

# Weapon motion-blur trailing ghosts
var weapon_ghost_1: Sprite2D
var weapon_ghost_2: Sprite2D
var _prev_wp_rot_1: float = 0.0
var _prev_wp_rot_2: float = 0.0

# Layered Child Sprites (under rig_content)
var cape_sprite: Sprite2D
var body_sprite: Sprite2D
var boots_sprite: Sprite2D
var armor_sprite: Sprite2D
var head_sprite: Sprite2D
var weapon_pivot: Node2D
var weapon_aura_sprite: Sprite2D
var weapon_sprite: Sprite2D
var shield_pivot: Node2D
var shield_sprite: Sprite2D
var trinket_orb: Sprite2D
var ring_spark_sprite: Sprite2D
var slash_drawer: SlashSmearDrawer

# Cached Textures
var _idle_frames: Array[Texture2D] = []
var _walk_frames: Array[Texture2D] = []
var _spin_frames: Array[Texture2D] = []
var _cape_frames: Array[Texture2D] = []
var _windup_tex: Texture2D = null
var _slash_tex: Array[Texture2D] = []
var _block_tex: Texture2D = null
var _leap_up_tex: Texture2D = null
var _leap_air_tex: Texture2D = null
var _leap_land_tex: Texture2D = null
var _helm_back_tex: Texture2D = null
var _armor_back_tex: Texture2D = null
var _active_armor_tex: Texture2D = null
var _active_helm_tex: Texture2D = null
var _hair_tex: Texture2D = null
var _orb_tex: Texture2D = null

var _hit_stop_timer: float = 0.0
var _showing_back_frame: bool = false

# Animation & Equipment State
var _anim_state: String = "idle"
var _anim_timer: float = 0.0
var _anim_frame: int = 0
var _time: float = 0.0
var _facing_left: bool = false
var _is_blocking: bool = false

var _head_dy: int = 0
var _torso_dy: int = 0

var _has_boots: bool = false
var _boots_tier: String = "leather"
var _boots_tint: Color = Color.WHITE

var _has_cape: bool = false
var _cape_tint: Color = Color(0.78, 0.22, 0.24, 1.0)

var _weapon_base_scale: float = 0.375
var _weapon_rarity: int = 0
var _weapon_rarity_col: Color = Color(1.0, 0.90, 0.45, 1.0)

var _shield_base_scale: float = 0.27
var _shield_base_tint: Color = Color.WHITE

var _has_trinket_orb: bool = false
var _orb_color: Color = Color(0.45, 0.82, 1.0, 0.92)
var _has_ring_glint: bool = false
var _ring_color: Color = Color(1.0, 0.82, 0.35, 0.90)

# Active Attack / Whirlwind State
var _attack_active: bool = false
var _attack_timer: float = 0.0
var _attack_duration: float = 0.22
var _attack_from_angle: float = -1.1
var _attack_to_angle: float = 1.0
var _attack_lunge_px: float = 0.0

var _whirlwind_active: bool = false
var _whirlwind_timer: float = 0.0
var _whirlwind_duration: float = 0.36

var _leap_active: bool = false
var _leap_timer: float = 0.0
var _leap_duration: float = 0.22
var _leap_ghost_accum: float = 0.0

var _land_squash_timer: float = 0.0
var _impact_timer: float = 0.0
var _parry_burst_timer: float = 0.0
var _walk_phase: float = 0.0
var _last_step_frame: int = -1
var _shield_snap: float = 0.0

var _hit_tween: Tween = null
var _nodes_built: bool = false

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_built()
	_update_frame_visuals()

static func _load_tex(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		var cached: Texture2D = _tex_cache[res_path]
		return cached
	if ResourceLoader.exists(res_path):
		var loaded: Resource = load(res_path)
		if loaded is Texture2D:
			var tex_res: Texture2D = loaded as Texture2D
			_tex_cache[res_path] = tex_res
			return tex_res
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img: Image = Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			var fallback_tex: ImageTexture = ImageTexture.create_from_image(img)
			_tex_cache[res_path] = fallback_tex
			return fallback_tex
	return null

func _ensure_built() -> void:
	if _nodes_built:
		return
	_nodes_built = true

	for i in range(4):
		_idle_frames.append(_load_tex(MODULAR_DIR + "body_idle_%d.png" % i))
		_spin_frames.append(_load_tex(MODULAR_DIR + "body_spin_%d.png" % i))
		_cape_frames.append(_load_tex(MODULAR_DIR + "cape_%d.png" % i))
	for i in range(6):
		_walk_frames.append(_load_tex(MODULAR_DIR + "body_walk_%d.png" % i))
	_windup_tex = _load_tex(MODULAR_DIR + "body_windup.png")
	_slash_tex = [
		_load_tex(MODULAR_DIR + "body_slash_1.png"),
		_load_tex(MODULAR_DIR + "body_slash_2.png"),
		_load_tex(MODULAR_DIR + "body_slash_3.png")
	]
	_block_tex = _load_tex(MODULAR_DIR + "body_block.png")
	_leap_up_tex = _load_tex(MODULAR_DIR + "body_leap_up.png")
	_leap_air_tex = _load_tex(MODULAR_DIR + "body_leap_air.png")
	_leap_land_tex = _load_tex(MODULAR_DIR + "body_leap_land.png")
	_helm_back_tex = _load_tex(MODULAR_DIR + "helm_back.png")
	_armor_back_tex = _load_tex(MODULAR_DIR + "armor_back.png")
	_hair_tex = _load_tex(MODULAR_DIR + "hair_default.png")
	_orb_tex = _load_tex(MODULAR_DIR + "trinket_orb.png")

	# Motion FX drawer at root (dust puffs + afterimage ghosts behind hero)
	fx_drawer = MotionFXDrawer.new()
	fx_drawer.name = "MotionFX"
	fx_drawer.z_index = -3
	add_child(fx_drawer)

	# Ground-anchored rig pivoting cleanly at feet (y = 14)
	rig_root = Node2D.new()
	rig_root.name = "RigRoot"
	rig_root.position = Vector2(0.0, 14.0)
	add_child(rig_root)

	rig_content = Node2D.new()
	rig_content.name = "RigContent"
	rig_content.position = Vector2(0.0, -14.0)
	rig_root.add_child(rig_content)

	# 1. CapeSprite (z=-2, behind body)
	cape_sprite = _make_layer_sprite("CapeSprite", -2)
	cape_sprite.visible = false
	cape_sprite.texture = _cape_frames[0]

	# 2. BodySprite (z=0)
	body_sprite = _make_layer_sprite("BodySprite", 0)
	body_sprite.texture = _idle_frames[0]

	# 3. BootsSprite (z=1)
	boots_sprite = _make_layer_sprite("BootsSprite", 1)
	boots_sprite.visible = false

	# 4. ArmorSprite (z=2)
	armor_sprite = _make_layer_sprite("ArmorSprite", 2)
	armor_sprite.visible = false

	# 5. HeadSprite (z=3, shows hair_default when no helmet is worn)
	head_sprite = _make_layer_sprite("HeadSprite", 3)
	head_sprite.texture = _hair_tex
	head_sprite.visible = true

	# Slash smear drawer (z=4, behind weapon blade / above armor)
	slash_drawer = SlashSmearDrawer.new()
	slash_drawer.name = "SlashSmear"
	slash_drawer.z_index = 4
	rig_content.add_child(slash_drawer)

	# 6. WeaponPivot -> WeaponSprite (z=4)
	weapon_pivot = Node2D.new()
	weapon_pivot.name = "WeaponPivot"
	weapon_pivot.z_index = 4
	weapon_pivot.position = Vector2(5.5, 2.5)
	weapon_pivot.visible = false
	rig_content.add_child(weapon_pivot)

	weapon_aura_sprite = Sprite2D.new()
	weapon_aura_sprite.name = "WeaponAuraSprite"
	weapon_aura_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	weapon_aura_sprite.offset = Vector2(13.0, -13.0)
	weapon_aura_sprite.rotation = PI * 0.25
	weapon_aura_sprite.visible = false
	var aura_mat := CanvasItemMaterial.new()
	aura_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	weapon_aura_sprite.material = aura_mat
	weapon_pivot.add_child(weapon_aura_sprite)

	weapon_sprite = Sprite2D.new()
	weapon_sprite.name = "WeaponSprite"
	weapon_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Anchor grip (bottom-left of 48x48 icon) at (0,0) and align blade along +X!
	weapon_sprite.offset = Vector2(13.0, -13.0)
	weapon_sprite.rotation = PI * 0.25
	weapon_pivot.add_child(weapon_sprite)

	ring_spark_sprite = Sprite2D.new()
	ring_spark_sprite.name = "RingSpark"
	ring_spark_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ring_spark_sprite.texture = _orb_tex
	ring_spark_sprite.scale = Vector2(0.42, 0.42)
	ring_spark_sprite.visible = false
	weapon_pivot.add_child(ring_spark_sprite)

	# Weapon motion-blur trailing ghosts (lag 1 & 2 frames behind active swing)
	weapon_ghost_1 = Sprite2D.new()
	weapon_ghost_1.name = "WeaponGhost1"
	weapon_ghost_1.z_index = 4
	weapon_ghost_1.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	weapon_ghost_1.offset = Vector2(13.0, -13.0)
	weapon_ghost_1.visible = false
	rig_content.add_child(weapon_ghost_1)

	weapon_ghost_2 = Sprite2D.new()
	weapon_ghost_2.name = "WeaponGhost2"
	weapon_ghost_2.z_index = 4
	weapon_ghost_2.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	weapon_ghost_2.offset = Vector2(13.0, -13.0)
	weapon_ghost_2.visible = false
	rig_content.add_child(weapon_ghost_2)

	# Hit-spark cross drawer
	hit_spark = HitSparkDrawer.new()
	hit_spark.name = "HitSpark"
	hit_spark.z_index = 7
	hit_spark.position = Vector2(14.0, 0.0)
	hit_spark.visible = false
	rig_content.add_child(hit_spark)

	# 7. ShieldPivot -> ShieldSprite (z=5)
	shield_pivot = Node2D.new()
	shield_pivot.name = "ShieldPivot"
	shield_pivot.z_index = 5
	shield_pivot.position = Vector2(-4.5, 2.5)
	shield_pivot.visible = false
	rig_content.add_child(shield_pivot)

	shield_sprite = Sprite2D.new()
	shield_sprite.name = "ShieldSprite"
	shield_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shield_pivot.add_child(shield_sprite)

	# 8. TrinketOrb (z=6, orbits hero when Trinket or Rare+ Ring equipped)
	trinket_orb = Sprite2D.new()
	trinket_orb.name = "TrinketOrb"
	trinket_orb.z_index = 6
	trinket_orb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	trinket_orb.texture = _orb_tex
	trinket_orb.scale = Vector2(0.75, 0.75)
	trinket_orb.visible = false
	add_child(trinket_orb)

func _make_layer_sprite(node_name: String, z_idx: int) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.name = node_name
	sp.z_index = z_idx
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rig_content.add_child(sp)
	return sp

# ── Public Paperdoll API ─────────────────────────────────────────────────────

func apply_equipment(inventory: InventoryComponent) -> void:
	_ensure_built()
	if inventory == null:
		return
	inventory._ensure_initialized()

	var weapon: ItemData = inventory.equipment[0]
	var armor: ItemData = inventory.equipment[1]
	var boots: ItemData = inventory.equipment[2]
	var talisman: ItemData = inventory.equipment[3]
	var trinket: ItemData = inventory.equipment[4]
	var helmet: ItemData = inventory.equipment[5]
	var shield: ItemData = inventory.equipment[6]
	var ring: ItemData = inventory.equipment[7]

	# [0] Weapon
	if weapon != null and (weapon.icon != null or weapon.icon_path != ""):
		var w_tex: Texture2D = weapon.icon if weapon.icon != null else _load_tex(weapon.icon_path)
		if w_tex != null:
			weapon_pivot.visible = true
			weapon_sprite.texture = w_tex
			weapon_aura_sprite.texture = w_tex
			weapon_ghost_1.texture = w_tex
			weapon_ghost_2.texture = w_tex
			var tex_w: float = float(max(1, w_tex.get_width()))
			var vis_sc: float = max(0.5, weapon.visual_scale)
			_weapon_base_scale = (18.0 / tex_w) * vis_sc
			weapon_sprite.scale = Vector2(_weapon_base_scale, _weapon_base_scale)
			weapon_ghost_1.scale = Vector2(_weapon_base_scale, _weapon_base_scale)
			weapon_ghost_2.scale = Vector2(_weapon_base_scale, _weapon_base_scale)
			_weapon_rarity = int(weapon.rarity)
			_weapon_rarity_col = ItemData.get_rarity_color(_weapon_rarity)
			weapon_sprite.modulate = Color.WHITE.lerp(_weapon_rarity_col, 0.12 if _weapon_rarity >= ItemData.Rarity.RARE else 0.0)
			weapon_aura_sprite.visible = (_weapon_rarity >= ItemData.Rarity.RARE)
			weapon_aura_sprite.scale = Vector2(_weapon_base_scale * 1.18, _weapon_base_scale * 1.18)
			weapon_aura_sprite.modulate = Color(_weapon_rarity_col.r, _weapon_rarity_col.g, _weapon_rarity_col.b, 0.42)
		else:
			weapon_pivot.visible = false
			weapon_aura_sprite.visible = false
	else:
		weapon_pivot.visible = false
		weapon_aura_sprite.visible = false
		_weapon_rarity = 0
		_weapon_rarity_col = Color(1.0, 0.90, 0.45, 1.0)

	# [6] Shield / Offhand
	if shield != null and (shield.icon != null or shield.icon_path != ""):
		var s_tex: Texture2D = shield.icon if shield.icon != null else _load_tex(shield.icon_path)
		if s_tex != null:
			shield_pivot.visible = true
			shield_sprite.texture = s_tex
			var s_w: float = float(max(1, s_tex.get_width()))
			_shield_base_scale = (13.0 / s_w) * max(0.5, shield.visual_scale)
			var s_rcol: Color = ItemData.get_rarity_color(int(shield.rarity))
			_shield_base_tint = Color.WHITE.lerp(s_rcol, 0.14 if int(shield.rarity) >= ItemData.Rarity.RARE else 0.0)
			shield_sprite.scale = Vector2(_shield_base_scale, _shield_base_scale)
			shield_sprite.modulate = _shield_base_tint
		else:
			shield_pivot.visible = false
	else:
		shield_pivot.visible = false

	# [1] Chest Armor
	if armor != null:
		var a_tier: String = _resolve_armor_tier(armor)
		_active_armor_tex = _load_tex(MODULAR_DIR + "armor_%s.png" % a_tier)
		armor_sprite.texture = _active_armor_tex
		armor_sprite.visible = (_active_armor_tex != null)
		var a_rcol: Color = ItemData.get_rarity_color(int(armor.rarity))
		armor_sprite.modulate = Color.WHITE.lerp(a_rcol, 0.18 if int(armor.rarity) >= ItemData.Rarity.UNCOMMON else 0.0)
	else:
		_active_armor_tex = null
		armor_sprite.visible = false

	# [5] Helmet (or Default Golden Hair when unequipped)
	if helmet != null:
		var h_tier: String = _resolve_helmet_tier(helmet)
		_active_helm_tex = _load_tex(MODULAR_DIR + "helm_%s.png" % h_tier)
		head_sprite.texture = _active_helm_tex
		head_sprite.visible = (_active_helm_tex != null)
		var h_rcol: Color = ItemData.get_rarity_color(int(helmet.rarity))
		head_sprite.modulate = Color.WHITE.lerp(h_rcol, 0.18 if int(helmet.rarity) >= ItemData.Rarity.UNCOMMON else 0.0)
	else:
		_active_helm_tex = _hair_tex
		head_sprite.texture = _hair_tex
		head_sprite.visible = (_hair_tex != null)
		head_sprite.modulate = Color.WHITE

	# [2] Boots
	if boots != null:
		_has_boots = true
		_boots_tier = _resolve_boots_tier(boots)
		var b_rcol: Color = ItemData.get_rarity_color(int(boots.rarity))
		_boots_tint = Color.WHITE.lerp(b_rcol, 0.18 if int(boots.rarity) >= ItemData.Rarity.UNCOMMON else 0.0)
		boots_sprite.modulate = _boots_tint
		boots_sprite.visible = true
	else:
		_has_boots = false
		boots_sprite.visible = false

	# [3] Talisman / [4] Trinket / Rare+ [1] Chest Armor -> Flowing Back Cape!
	var armor_grants_cape: bool = (armor != null and int(armor.rarity) >= ItemData.Rarity.RARE)
	_has_cape = (talisman != null) or (trinket != null) or armor_grants_cape
	if _has_cape:
		var best_rarity: int = -1
		if talisman != null:
			best_rarity = max(best_rarity, int(talisman.rarity))
		if trinket != null:
			best_rarity = max(best_rarity, int(trinket.rarity))
		if armor_grants_cape:
			best_rarity = max(best_rarity, int(armor.rarity))
		_cape_tint = _cape_color_for_rarity(best_rarity)
		cape_sprite.modulate = _cape_tint
		cape_sprite.visible = true
	else:
		cape_sprite.visible = false

	# [4] Trinket/Artifact or [7] Rare+ Ring -> Orbiting Arcane Mote (plus gauntlet glint for any Ring!)
	var rare_ring: bool = (ring != null and int(ring.rarity) >= ItemData.Rarity.RARE)
	_has_trinket_orb = (trinket != null) or rare_ring
	if _has_trinket_orb:
		var orb_item: ItemData = trinket if trinket != null else ring
		_orb_color = _resolve_accessory_color(orb_item)
		trinket_orb.modulate = _orb_color
		trinket_orb.visible = true
	else:
		trinket_orb.visible = false

	_has_ring_glint = (ring != null)
	if _has_ring_glint:
		_ring_color = _resolve_accessory_color(ring)
		ring_spark_sprite.modulate = _ring_color
		ring_spark_sprite.visible = weapon_pivot.visible
	else:
		ring_spark_sprite.visible = false

	_update_frame_visuals()

func set_facing_left(left: bool) -> void:
	_facing_left = left
	var abs_x: float = absf(scale.x)
	if abs_x < 0.0001:
		abs_x = 1.0
	scale.x = -abs_x if left else abs_x

func is_facing_left() -> bool:
	return _facing_left

func set_blocking(blocking: bool) -> void:
	_ensure_built()
	if _is_blocking == blocking:
		return
	_is_blocking = blocking
	if blocking:
		_anim_state = "block"
	elif _anim_state == "block":
		_anim_state = "idle"
	_update_frame_visuals()

func set_anim_state(state: String) -> void:
	_ensure_built()
	var next_state: String = state
	if next_state == "block":
		_is_blocking = true
	elif _is_blocking and next_state != "block":
		# Preserve block stance while actively blocking unless explicitly cleared
		pass
	if _anim_state != next_state:
		_anim_state = next_state
		_anim_frame = 0
		_anim_timer = 0.0
		_update_frame_visuals()

func play_attack(combo_step: int, duration: float = 0.22) -> void:
	play_swing(combo_step, 0.0, duration)

var _combo_step_active: int = 0

func _get_world_fx_parent() -> Node:
	# Only spawn world-space FX when inside gameplay tree (never inside SubViewport previews)
	var p: Node = get_parent()
	if p != null and p.is_in_group("player"):
		return p.get_parent()
	return null

func _spawn_world_dust(local_offset: Vector2, local_vel: Vector2, r: float, life: float, col: Color) -> void:
	var wp: Node = _get_world_fx_parent()
	if wp != null:
		var sign_x: float = -1.0 if _facing_left else 1.0
		var puff := WorldDustPuff.new()
		puff.position = global_position + Vector2(local_offset.x * sign_x, local_offset.y)
		puff.vel = Vector2(local_vel.x * sign_x, local_vel.y)
		puff.radius = r
		puff.life = life
		puff.max_life = life
		puff.col = col
		puff.z_index = 2
		wp.add_child(puff)
	elif fx_drawer:
		fx_drawer.add_puff(local_offset, local_vel, r, life, col)

func _spawn_world_ghost(tint: Color, life: float) -> void:
	var wp: Node = _get_world_fx_parent()
	if wp != null and body_sprite and body_sprite.texture:
		var g := WorldAfterimage.new()
		g.texture = body_sprite.texture
		g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		g.global_position = body_sprite.global_position
		g.scale = Vector2(-absf(scale.x) if _facing_left else absf(scale.x), absf(scale.y))
		g.modulate = tint
		g.life = life
		g.max_life = life
		g.z_index = 3
		wp.add_child(g)
	elif fx_drawer:
		fx_drawer.add_ghost(Vector2(0.0, rig_root.position.y - 14.0), 8.5, life, tint)

func play_swing(combo_step: int, target_angle: float, duration: float) -> void:
	_ensure_built()
	_attack_active = true
	_attack_timer = 0.0
	_attack_duration = maxf(0.10, duration)
	_combo_step_active = posmod(combo_step, 3)

	# target_angle is in local forward-facing space (clamped to front hemisphere)
	var base_ang: float = clampf(target_angle, -1.25, 1.25)
	match _combo_step_active:
		0:
			_attack_from_angle = base_ang - 1.28
			_attack_to_angle = base_ang + 1.05
			_attack_lunge_px = 2.0
		1:
			_attack_from_angle = base_ang + 1.15
			_attack_to_angle = base_ang - 1.22
			_attack_lunge_px = 2.2
		_:
			# 3rd-hit heavy executioner cleave!
			_attack_from_angle = base_ang - 1.58
			_attack_to_angle = base_ang + 1.32
			_attack_lunge_px = 3.8

	_prev_wp_rot_1 = _attack_from_angle
	_prev_wp_rot_2 = _attack_from_angle

	slash_drawer.active = true
	slash_drawer.is_cyclone = false
	slash_drawer.angle_from = _attack_from_angle
	slash_drawer.angle_to = _attack_to_angle
	slash_drawer.outer_radius = 22.5 if _combo_step_active == 2 else 19.5
	slash_drawer.progress = 0.0
	slash_drawer.smear_color = _weapon_rarity_col if _weapon_rarity >= ItemData.Rarity.UNCOMMON else Color(1.0, 0.90, 0.45, 0.85)
	slash_drawer.queue_redraw()
	_spawn_world_dust(Vector2(-3.0, 12.5), Vector2(-18.0, -4.0), 2.4, 0.24, Color(0.84, 0.76, 0.62, 0.85))

func play_leap(duration: float = 0.22) -> void:
	_ensure_built()
	_leap_active = true
	_leap_timer = 0.0
	_leap_duration = maxf(0.14, duration)
	_leap_ghost_accum = 0.0
	_anim_state = "leap"
	for i in range(3):
		_spawn_world_dust(Vector2(randf_range(-5.0, 5.0), 12.0), Vector2(randf_range(-18.0, 18.0), randf_range(-14.0, -4.0)), randf_range(2.2, 3.2), 0.28, Color(0.84, 0.76, 0.62, 0.85))

func play_parry_burst() -> void:
	_ensure_built()
	_parry_burst_timer = 0.22
	_shield_snap = 1.4
	if hit_spark:
		hit_spark.position = Vector2(9.0, 0.0)
		hit_spark.trigger(true)
	for i in range(5):
		var ang: float = float(i) * (TAU / 5.0)
		_spawn_world_dust(Vector2(6.0, 1.0), Vector2(cos(ang), sin(ang)) * 34.0, 2.5, 0.25, Color(1.0, 0.90, 0.35, 0.95))
	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()
	modulate = Color(2.6, 2.2, 1.1, 1.0)
	_hit_tween = create_tween()
	_hit_tween.tween_property(self, "modulate", Color.WHITE, 0.14)

func play_hit_impact(is_heavy: bool = false) -> void:
	_impact_timer = 0.085 if is_heavy else 0.065
	_hit_stop_timer = 0.048 if is_heavy else 0.032
	if hit_spark:
		hit_spark.position = Vector2(16.0, randf_range(-4.0, 4.0))
		hit_spark.trigger(is_heavy)

func play_whirlwind(duration: float) -> void:
	_ensure_built()
	_whirlwind_active = true
	_whirlwind_timer = 0.0
	_whirlwind_duration = maxf(0.16, duration)
	_attack_active = false

	slash_drawer.active = true
	slash_drawer.is_cyclone = true
	slash_drawer.progress = 0.0
	slash_drawer.cyclone_phase = 0.0
	slash_drawer.smear_color = _weapon_rarity_col if _weapon_rarity >= ItemData.Rarity.UNCOMMON else Color(1.0, 0.82, 0.28, 0.88)
	slash_drawer.queue_redraw()
	for i in range(4):
		var ang: float = float(i) * (TAU / 4.0)
		_spawn_world_dust(Vector2(cos(ang) * 8.0, 12.0), Vector2(cos(ang), sin(ang) * 0.4) * 28.0, 2.6, 0.30, Color(0.86, 0.78, 0.62, 0.85))

func flash_hit() -> void:
	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()
	modulate = Color(4.5, 4.5, 4.5, 1.0)
	_hit_tween = create_tween()
	_hit_tween.tween_property(self, "modulate", Color.WHITE, 0.09)

# ── Per-Frame Animation Update ───────────────────────────────────────────────

func _process(delta: float) -> void:
	if not _nodes_built:
		return
	_time += delta
	_anim_timer += delta

	# Step hit-spark & hit-stop freeze
	if hit_spark:
		hit_spark.step(delta)
	if _hit_stop_timer > 0.0:
		_hit_stop_timer = maxf(0.0, _hit_stop_timer - delta)
		if fx_drawer:
			fx_drawer.step(delta)
		return

	# Advance body frame timer
	var frame_count: int = 4
	var fps: float = 5.5
	if _anim_state == "walk":
		frame_count = 6
		fps = 12.0
		_walk_phase += delta * 14.0
	elif _anim_state == "leap":
		fps = 12.0

	var frame_dur: float = 1.0 / fps
	if _anim_timer >= frame_dur:
		_anim_timer -= frame_dur
		_anim_frame = (_anim_frame + 1) % frame_count
		# Spawn world-space footstep dust puff on run contact frames 0 & 3!
		if _anim_state == "walk" and (_anim_frame == 0 or _anim_frame == 3) and _anim_frame != _last_step_frame:
			_last_step_frame = _anim_frame
			_spawn_world_dust(Vector2(-3.0, 12.5), Vector2(randf_range(-16.0, -5.0), randf_range(-8.0, -2.0)), randf_range(1.6, 2.5), 0.26, Color(0.76, 0.68, 0.56, 0.80))

	if _anim_state != "walk":
		_last_step_frame = -1

	# Step secondary timers
	if _land_squash_timer > 0.0:
		_land_squash_timer = maxf(0.0, _land_squash_timer - delta)
	if _impact_timer > 0.0:
		_impact_timer = maxf(0.0, _impact_timer - delta)
	if _parry_burst_timer > 0.0:
		_parry_burst_timer = maxf(0.0, _parry_burst_timer - delta)
	_shield_snap = lerpf(_shield_snap, 1.0 if _is_blocking else 0.0, minf(1.0, delta * 18.0))

	# Advance airborne Heroic Leap
	if _leap_active:
		_leap_timer += delta
		_leap_ghost_accum += delta
		if _leap_ghost_accum >= 0.045:
			_leap_ghost_accum = 0.0
			_spawn_world_ghost(Color(0.55, 0.85, 1.0, 0.85), 0.20)
		if _leap_timer >= _leap_duration:
			_leap_active = false
			_land_squash_timer = 0.14
			for i in range(6):
				var dir_x: float = -1.0 if (i % 2 == 0) else 1.0
				_spawn_world_dust(Vector2(dir_x * 3.0, 12.5), Vector2(dir_x * randf_range(14.0, 30.0), randf_range(-10.0, -2.0)), randf_range(2.2, 3.4), 0.32, Color(0.84, 0.76, 0.62, 0.90))

	# Advance active melee swing or whirlwind
	if _whirlwind_active:
		_whirlwind_timer += delta
		var ww_t: float = clampf(_whirlwind_timer / _whirlwind_duration, 0.0, 1.0)
		slash_drawer.progress = ww_t
		slash_drawer.cyclone_phase = ww_t * TAU * 2.2
		slash_drawer.queue_redraw()
		if Engine.get_frames_drawn() % 3 == 0:
			_spawn_world_ghost(_weapon_rarity_col, 0.16)
		if _whirlwind_timer >= _whirlwind_duration:
			_whirlwind_active = false
			slash_drawer.active = false
			slash_drawer.queue_redraw()
	elif _attack_active:
		_attack_timer += delta
		var atk_t: float = clampf(_attack_timer / _attack_duration, 0.0, 1.0)
		slash_drawer.progress = atk_t
		slash_drawer.queue_redraw()
		if _attack_timer >= _attack_duration:
			_attack_active = false
			slash_drawer.active = false
			slash_drawer.queue_redraw()

	if fx_drawer:
		fx_drawer.step(delta)

	_update_frame_visuals()

func _update_frame_visuals() -> void:
	if not _nodes_built:
		return

	var boot_pose: String = "idle"
	_showing_back_frame = false
	var head_dx: int = 0
	var torso_dx: int = 0

	if _whirlwind_active:
		var wp_spin: float = clampf(_whirlwind_timer / maxf(0.01, _whirlwind_duration), 0.0, 1.0)
		var spin_idx: int = int(floor(wp_spin * 8.0)) % 4
		body_sprite.texture = _spin_frames[spin_idx]
		_showing_back_frame = (spin_idx == 2)
		_head_dy = 0
		_torso_dy = 0
		boot_pose = "idle"
	elif _attack_active:
		var ap_pose: float = clampf(_attack_timer / maxf(0.01, _attack_duration), 0.0, 1.0)
		if ap_pose < 0.20:
			body_sprite.texture = _windup_tex
			head_dx = -2
			torso_dx = -1
			_head_dy = 1
			_torso_dy = 1
		else:
			body_sprite.texture = _slash_tex[_combo_step_active]
			if _combo_step_active == 0:
				head_dx = 2; torso_dx = 2; _head_dy = 1; _torso_dy = 1
			elif _combo_step_active == 1:
				head_dx = 1; torso_dx = 1; _head_dy = -1; _torso_dy = -1
			else:
				head_dx = 3; torso_dx = 2; _head_dy = 2; _torso_dy = 2
		boot_pose = "idle"
	elif _leap_active:
		var lt_p: float = clampf(_leap_timer / maxf(0.01, _leap_duration), 0.0, 1.0)
		if lt_p < 0.30:
			body_sprite.texture = _leap_up_tex
			head_dx = 1; torso_dx = 1; _head_dy = -2; _torso_dy = -2
		elif lt_p < 0.80:
			body_sprite.texture = _leap_air_tex
			head_dx = 2; torso_dx = 1; _head_dy = -1; _torso_dy = -1
		else:
			body_sprite.texture = _leap_land_tex
			head_dx = 1; torso_dx = 1; _head_dy = 3; _torso_dy = 2
		boot_pose = "leap"
	elif _is_blocking:
		body_sprite.texture = _block_tex
		_head_dy = 2
		_torso_dy = 2
		boot_pose = "idle"
	elif _anim_state == "walk":
		var wf_idx: int = _anim_frame % 6
		body_sprite.texture = _walk_frames[wf_idx]
		head_dx = 1
		torso_dx = 1
		if wf_idx in [0, 3]:
			_head_dy = -1; _torso_dy = -1
		elif wf_idx in [2, 5]:
			_head_dy = -2; _torso_dy = -2
		else:
			_head_dy = 0; _torso_dy = 0
		boot_pose = "walk_%d" % wf_idx
	else:
		var f_idx: int = _anim_frame % 4
		body_sprite.texture = _idle_frames[f_idx]
		_head_dy = 1 if f_idx == 2 else 0
		_torso_dy = 1 if f_idx == 2 else 0
		boot_pose = "idle"

	# Lock Armor & Head/Helmet pixel-for-pixel to body pose (and swap back-views on Whirlwind spin_2!)
	if _showing_back_frame:
		if _active_armor_tex != null:
			armor_sprite.texture = _armor_back_tex
		if _active_helm_tex != null and _active_helm_tex != _hair_tex:
			head_sprite.texture = _helm_back_tex
	else:
		if _active_armor_tex != null:
			armor_sprite.texture = _active_armor_tex
		if _active_helm_tex != null:
			head_sprite.texture = _active_helm_tex

	armor_sprite.position = Vector2(float(torso_dx), float(_torso_dy))
	head_sprite.position = Vector2(float(head_dx), float(_head_dy))

	# Sync Boots pose texture (6-frame run cycle boots!)
	if _has_boots:
		var b_tex: Texture2D = _load_tex(MODULAR_DIR + "boots_%s_%s.png" % [_boots_tier, boot_pose])
		if b_tex == null:
			b_tex = _load_tex(MODULAR_DIR + "boots_%s_idle.png" % _boots_tier)
		boots_sprite.texture = b_tex
		boots_sprite.position = Vector2.ZERO

	# Sync 4-frame flowing Cape
	if _has_cape:
		var cape_idx: int = int(floor(_time * (14.0 if _anim_state == "walk" or _whirlwind_active else 6.0))) % 4
		cape_sprite.texture = _cape_frames[cape_idx]
		cape_sprite.position = Vector2(float(torso_dx), float(_torso_dy))
		cape_sprite.z_index = 4 if _showing_back_frame else -2

	# Sync RigRoot squash-stretch, body lean, & airborne arc (pivoted at feet y=14)
	var rig_scale := Vector2.ONE
	var rig_rot := 0.0
	var rig_pos := Vector2(0.0, 14.0)

	if _leap_active:
		var lt: float = clampf(_leap_timer / maxf(0.01, _leap_duration), 0.0, 1.0)
		var arc_h: float = sin(lt * PI) * 14.0
		rig_pos.y = 14.0 - arc_h
		rig_scale = Vector2(0.85, 1.18).lerp(Vector2(1.06, 0.94), lt)
		rig_rot = deg_to_rad(14.0) * sin(lt * PI)
	elif _whirlwind_active:
		var wp: float = clampf(_whirlwind_timer / maxf(0.01, _whirlwind_duration), 0.0, 1.0)
		rig_pos.y = 14.0 - absf(sin(wp * TAU * 2.0)) * 2.5
		rig_scale = Vector2(1.08, 0.93)
		rig_rot = sin(wp * TAU * 2.0) * deg_to_rad(10.0)
	elif _attack_active:
		var ap: float = clampf(_attack_timer / maxf(0.01, _attack_duration), 0.0, 1.0)
		if ap < 0.18:
			# Coiled anticipation wind-up!
			var wt: float = ap / 0.18
			rig_rot = deg_to_rad(-8.5) * wt
			rig_scale = Vector2.ONE.lerp(Vector2(1.09, 0.92), wt)
			rig_pos.x = -1.2 * wt
		elif ap < 0.62:
			# Explosive forward cleave snap!
			var st: float = (ap - 0.18) / 0.44
			var snap: float = 1.0 - pow(1.0 - st, 2.6)
			rig_rot = lerpf(deg_to_rad(-8.5), deg_to_rad(11.0), snap)
			rig_scale = Vector2(1.12, 0.91)
			rig_pos.x = lerpf(-1.2, _attack_lunge_px * 1.4, snap)
		else:
			# Smooth damped follow-through settle
			var ft: float = (ap - 0.62) / 0.38
			rig_rot = lerpf(deg_to_rad(11.0), 0.0, ft)
			rig_scale = Vector2(1.12, 0.91).lerp(Vector2.ONE, ft)
			rig_pos.x = lerpf(_attack_lunge_px * 1.4, 0.0, ft)
	elif _is_blocking:
		rig_scale = Vector2(1.10, 0.90)
		rig_rot = deg_to_rad(-3.5) if _parry_burst_timer > 0.0 else deg_to_rad(3.0)
		rig_pos.x = -1.8 if _parry_burst_timer > 0.0 else 0.0
	elif _anim_state == "walk":
		var hop: float = absf(sin(_walk_phase))
		rig_pos.y = 14.0 - hop * 2.4
		rig_rot = deg_to_rad(5.5)
		rig_scale = Vector2(1.06, 0.94).lerp(Vector2(0.96, 1.05), hop)
	else:
		# Smooth alive sinusoidal idle breathing
		var breath: float = sin(_time * 3.1)
		rig_scale = Vector2(1.0 + breath * 0.015, 1.0 - breath * 0.015)

	# Overlay juicy landing squash!
	if _land_squash_timer > 0.0:
		var lt_s: float = _land_squash_timer / 0.13
		rig_scale = rig_scale.lerp(Vector2(1.24, 0.78), lt_s)

	# Overlay crunchy melee hit-impact squash!
	if _impact_timer > 0.0:
		var it_s: float = _impact_timer / 0.065
		rig_scale *= Vector2(1.0 + 0.08 * it_s, 1.0 - 0.08 * it_s)

	rig_root.position = rig_pos
	rig_root.rotation = rig_rot
	rig_root.scale = rig_scale

	# Sync Weapon hand anchor, angle & aura pulse
	if weapon_pivot.visible:
		var hand_base := Vector2(5.5, 2.5 + float(_torso_dy))
		if _whirlwind_active:
			var ww_prog: float = clampf(_whirlwind_timer / maxf(0.01, _whirlwind_duration), 0.0, 1.0)
			var spin_ang: float = ww_prog * TAU * 2.2
			weapon_pivot.position = Vector2(cos(spin_ang) * 5.8, 1.5 + sin(spin_ang) * 3.2)
			weapon_pivot.rotation = spin_ang
		elif _attack_active:
			var p: float = clampf(_attack_timer / maxf(0.01, _attack_duration), 0.0, 1.0)
			if p < 0.18:
				var wt: float = p / 0.18
				weapon_pivot.position = hand_base + Vector2(-1.6 * wt, -1.2 * wt)
				weapon_pivot.rotation = _attack_from_angle - signf(_attack_to_angle - _attack_from_angle) * 0.25 * wt
			elif p < 0.66:
				var st: float = (p - 0.18) / 0.48
				var eased: float = 1.0 - pow(1.0 - st, 2.6)
				var lunge: float = sin(st * PI) * _attack_lunge_px
				weapon_pivot.position = hand_base + Vector2(lunge, 0.0)
				weapon_pivot.rotation = lerpf(_attack_from_angle, _attack_to_angle, eased)
			else:
				var ft: float = (p - 0.66) / 0.34
				weapon_pivot.position = hand_base
				weapon_pivot.rotation = lerpf(_attack_to_angle, deg_to_rad(-42.0), ft)
		elif _is_blocking:
			weapon_pivot.position = Vector2(2.5, 1.5 + float(_torso_dy))
			weapon_pivot.rotation = deg_to_rad(-76.0)
		elif _anim_state == "leap":
			weapon_pivot.position = hand_base + Vector2(1.0, -1.5)
			weapon_pivot.rotation = deg_to_rad(-72.0)
		elif _anim_state == "walk":
			var swing_offset: float = sin(_walk_phase) * 0.36
			weapon_pivot.position = hand_base + Vector2(sin(_walk_phase) * 1.1, 0.0)
			weapon_pivot.rotation = deg_to_rad(-34.0) + swing_offset
		else:
			weapon_pivot.position = hand_base
			weapon_pivot.rotation = deg_to_rad(-42.0) + sin(_time * 2.8) * 0.06

		if weapon_aura_sprite.visible:
			var pulse: float = 0.5 + 0.5 * sin(_time * 5.2)
			var a_sc: float = _weapon_base_scale * (1.14 + 0.08 * pulse)
			weapon_aura_sprite.scale = Vector2(a_sc, a_sc)
			weapon_aura_sprite.modulate.a = 0.30 + 0.20 * pulse

		# Update Weapon Motion-Blur Ghost Trail during active swings / Whirlwind
		var trail_on: bool = _attack_active or _whirlwind_active
		weapon_ghost_1.visible = trail_on
		weapon_ghost_2.visible = trail_on
		if trail_on:
			weapon_ghost_1.position = weapon_pivot.position
			weapon_ghost_1.rotation = _prev_wp_rot_1 + PI * 0.25
			weapon_ghost_1.modulate = Color(_weapon_rarity_col.r, _weapon_rarity_col.g, _weapon_rarity_col.b, 0.45)
			weapon_ghost_2.position = weapon_pivot.position
			weapon_ghost_2.rotation = _prev_wp_rot_2 + PI * 0.25
			weapon_ghost_2.modulate = Color(_weapon_rarity_col.r, _weapon_rarity_col.g, _weapon_rarity_col.b, 0.22)
			_prev_wp_rot_2 = _prev_wp_rot_1
			_prev_wp_rot_1 = weapon_pivot.rotation

		ring_spark_sprite.visible = _has_ring_glint
		if _has_ring_glint:
			ring_spark_sprite.modulate.a = 0.65 + 0.30 * sin(_time * 6.0)
	else:
		weapon_ghost_1.visible = false
		weapon_ghost_2.visible = false

	# Sync Shield off-hand / damped spring guard snap
	if shield_pivot.visible:
		var rest_pos := Vector2(-4.5, 2.5 + float(_torso_dy) + (-sin(_walk_phase) * 0.9 if _anim_state == "walk" else 0.0))
		var guard_pos := Vector2(5.8, 0.8 + float(_torso_dy))
		shield_pivot.position = rest_pos.lerp(guard_pos, clampf(_shield_snap, 0.0, 1.35))
		var guard_sc: float = _shield_base_scale * lerpf(1.0, 1.16, clampf(_shield_snap, 0.0, 1.25))
		shield_sprite.scale = Vector2(guard_sc, guard_sc)
		if _parry_burst_timer > 0.0:
			shield_sprite.modulate = Color(2.2, 2.0, 1.25, 1.0)
		elif _is_blocking:
			shield_sprite.modulate = Color(1.42, 1.38, 1.20, 1.0)
		else:
			shield_sprite.modulate = _shield_base_tint

	# Sync Orbiting Trinket / Rare+ Ring Arcane Mote
	if _has_trinket_orb:
		var orb_ang: float = _time * 2.6
		trinket_orb.position = Vector2(cos(orb_ang) * 10.5, -2.5 + sin(orb_ang) * 4.2 + sin(_time * 4.4) * 0.8)
		trinket_orb.z_index = 6 if sin(orb_ang) >= 0.0 else -1
		var orb_pulse: float = 0.68 + 0.14 * sin(_time * 5.0)
		trinket_orb.scale = Vector2(orb_pulse, orb_pulse)

# ── Tier & Color Helpers ─────────────────────────────────────────────────────

static func _resolve_armor_tier(item: ItemData) -> String:
	var nm: String = item.name.to_lower()
	var ic: String = item.icon_path.to_lower()
	if "plate" in nm or "sovereign" in nm or "cuirass" in nm or "armor 4" in ic or "armor 5" in ic:
		return "plate"
	if "scale" in nm or "hauberk" in nm or "chain" in nm or "mail" in nm or "armor 3" in ic or "armor 2" in ic:
		return "scale"
	return "leather"

static func _resolve_helmet_tier(item: ItemData) -> String:
	var nm: String = item.name.to_lower()
	var ic: String = item.icon_path.to_lower()
	if "greathelm" in nm or "crusader" in nm or "crown" in nm or "helmet 5" in ic or "helmet 4" in ic:
		return "greathelm"
	if "horn" in nm or "warhelm" in nm or "berserk" in nm or "helmet 3" in ic:
		return "horned"
	return "barbute"

static func _resolve_boots_tier(item: ItemData) -> String:
	var nm: String = item.name.to_lower()
	var ic: String = item.icon_path.to_lower()
	if "wing" in nm or "sabaton" in nm or "footwear 5" in ic or "footwear 4" in ic:
		return "winged"
	if "greave" in nm or "iron" in nm or "plate" in nm or "footwear 3" in ic or "footwear 2" in ic:
		return "greaves"
	return "leather"

static func _cape_color_for_rarity(rarity: int) -> Color:
	match rarity:
		ItemData.Rarity.LEGENDARY:
			return Color(0.98, 0.74, 0.22, 1.0)
		ItemData.Rarity.EPIC:
			return Color(0.68, 0.30, 0.94, 1.0)
		ItemData.Rarity.RARE:
			return Color(0.24, 0.56, 0.98, 1.0)
		ItemData.Rarity.UNCOMMON:
			return Color(0.26, 0.76, 0.42, 1.0)
		_:
			return Color(0.80, 0.22, 0.24, 1.0)

static func _resolve_accessory_color(item: ItemData) -> Color:
	if item == null:
		return Color(0.55, 0.85, 1.0, 0.92)
	var nm: String = item.name.to_lower()
	if "emerald" in nm or "venom" in nm:
		return Color(0.32, 0.96, 0.52, 0.95)
	if "ruby" in nm or "heartstone" in nm or "blood" in nm:
		return Color(1.0, 0.36, 0.38, 0.95)
	if "storm" in nm or "astral" in nm:
		return Color(0.42, 0.82, 1.0, 0.95)
	var rcol: Color = ItemData.get_rarity_color(int(item.rarity))
	return Color(rcol.r, rcol.g, rcol.b, 0.95)
