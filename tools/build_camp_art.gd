extends SceneTree
## Draws the Old Master, the coffer with every step of its lid, and the LifeGem:
##   godot --headless --path . -s tools/build_camp_art.gd

const DIR := "res://src/Assets/World/npc/"

# --- The Old Master, looking right -------------------------------------------------
const MASTER_COL := {
	"K": "000000", "H": "2f2722", "h": "493c33", "I": "66554a", "R": "7c2420", "r": "4d1614", "y": "b88a35",
	"s": "d59c74", "S": "a56e50", "W": "ffffff", "w": "cfcfd2", "x": "7c2420", "M": "3a1512",
	"B": "d6d3ca", "L": "f1efe8", "g": "a9a59c", "G": "7b7872",
	"C": "56606e", "c": "3b424e", "D": "262a33", "u": "5b1c1c", "k": "4a3526",
	"t": "8a6238", "T": "5a3d22", "m": "c4cad4", "n": "7f8794", "o": "d1a544", "e": "ff8a2a", "E": "ffd35e", "F": "fff6cf",
}
const HAT := [
	"......KKKK..............",
	".....KHhhhKK............",
	".....KHHhhhIK...........",
	"......KKHhhhIK..........",
	".......KHhhhhIK.........",
	"......KHHhhhhhIK........",
	"......KHHhhhhhhIK.......",
	".....KrrrRRRRRRRRK......",
	".....KrrrRRRRyyRRK......",
	"KKKKKKHHHhhhhhyhhKKKKKK.",
	"KHHHHHhhhhhhhhhhIIIIIIIK",
	".KKKHHHHHHHHHhhhhhhhhKK.",
	"....KKKKKKKKKKKKKKKKK...",
]
const MAN := [
	"....KGGSSSSSSSSSSSSK....",
	"....KgGSKKKSssKKKSxK....",
	"....KgGKwWWKssKwwKxK....",
	"....KgGKWWWKssKWWKxK....",
	"....KgSSWWwSsssWwSsK....",
	"....KgggSSBBBsSBBBBK....",
	"...KKggBBBBBMMBBBBLK....",
	"..KCKgBBBBBBBBBBBBLK....",
	".KCcKgBBgBBBBgBBBBLKK...",
	".KCccKgBBgBBBBgBBBKcCK..",
	"KCCccKgBBBgBBBBgBLKcCKK.",
	"KCcccKKgBBBgBBBBBKccCssK",
	"KCcccuKgBBBgBBBBLKccKsSK",
	"KDcccuKKgBBBgBBBKuccKKK.",
	"KDccccuKgBBBBgBBKucCK...",
	"KDDcccuKKgBBBBBKuccCK...",
	"KDDcccKyyKgBBBKyyccCK...",
	"KDDccccucKKgBKcucccCK...",
	".KDccccuccKKKcuccccCK...",
	".KDDcccucccccuccccCK....",
	".KDDcccKcccccKccccCK....",
	"..KDDKcKDccccKDcKcK.....",
	"..KKkKKKkkKKkkKKkKKK....",
	"....KKKK.KKKKKKKK.......",
]
## What he has taught with: an axe and a sword on his back.
const PACK := [
	"..KKK......",
	".KmmmKKK...",
	"KmmnnKoK...",
	"KmnnKTKoK..",
	"KmnnKTtKoK.",
	".KmmKKTtKoK",
	"..KKK.KTtKo",
	"...KmK.KTtK",
	"....KmK.KTt",
	".....KKK.KT",
	"..........K",
]
const STAFF := [
	"..KKKKK...",
	".KtttttK..",
	"KttKKKTtK.",
	"KtTK.KKTK.",
	"KtTK...KK.",
	"KtTK......",
	"KKTK......",
	"KtTK......",
]
const LANTERN := [
	"...K...",
	"..KnK..",
	".KnnnK.",
	"KnKKKnK",
	"KKeEeKK",
	"KnEFEnK",
	"KKeEeKK",
	"KnnnnnK",
	".KKKKK.",
]

const GEM := [
	"......KK......",
	".....KrrK.....",
	"....KrWpKK....",
	"...KrWpprrK...",
	"..KrWppprrdK..",
	".KrWpppprrddK.",
	".KpWppprrrddK.",
	".KppppprrrddK.",
	".KrppprrrdddK.",
	"..KrpprrrddK..",
	"...KrprrddK...",
	"....KrrddK....",
	".....KrdK.....",
	"......KK......",
]
const GEM_COL := {"K": "1a0308", "W": "ffffff", "p": "ff9db0", "r": "e8365a", "d": "8f1236"}


# --- The coffer: a solid model, seen from the front and above, broken down to pixels ---
const FRAMES := 14
const SIZE := Vector2i(68, 74) # Of one frame
const PITCH := 0.56            # How far above it the eye is
const HALF := 26.0             # Half its width
const DEEP := 28.0
const FEET := 3.0
const TALL := 18.0             # Of the box, without the lid
const ARCH := 12.0             # Of the lid
const OPEN := 1.92             # The lid leans back a little past upright

enum Mat {NONE, WOOD, IRON, BRASS, HEAP, VELVET, HOLE, RUBY, SAPPHIRE}
# Dark to light
const RAMPS := {
	Mat.WOOD: ["170c08", "29160d", "3f2415", "57331e", "704629"],
	Mat.IRON: ["121318", "262932", "434753", "6b7180", "a9b0be"],
	Mat.BRASS: ["301c07", "6b4412", "a9751f", "dcae3c", "ffeca0"],
	Mat.HEAP: ["5a350a", "9a6416", "d69c2b", "f7cf55", "fff3b8"],
	Mat.VELVET: ["150407", "26070c", "3b0c13", "54121b", "6d1a25"],
	Mat.HOLE: ["000000", "000000", "050505", "080808", "0c0c0c"],
	Mat.RUBY: ["4a0713", "8f1236", "d42a4f", "ff6f86", "ffd9df"],
	Mat.SAPPHIRE: ["0a1a4a", "163a8f", "2f6fd4", "7ab4ff", "e0f0ff"],
}

var _turn := 0.0
var _mat := Mat.NONE


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_master()
	_gem()
	var strip := Image.create(SIZE.x * FRAMES, SIZE.y, false, Image.FORMAT_RGBA8)
	for i in FRAMES:
		strip.blit_rect(_coffer(OPEN * i / (FRAMES - 1)), Rect2i(Vector2i.ZERO, SIZE), Vector2i(i * SIZE.x, 0))
	strip.save_png(DIR + "coffer.png")
	quit()


func _stamp(img: Image, rows: Array, at: Vector2i) -> void:
	for y in rows.size():
		for x in (rows[y] as String).length():
			var c: String = rows[y][x]
			if c != "." and Rect2i(Vector2i.ZERO, img.get_size()).has_point(at + Vector2i(x, y)):
				img.set_pixelv(at + Vector2i(x, y), Color.html(MASTER_COL[c]))


## Four steps: the lantern swings, the beard and hat breathe.
func _master() -> void:
	for rows: Array in [HAT, MAN]:
		for row: String in rows:
			assert(row.length() == 24, "Bad row: " + row)
	var strip := Image.create(46 * 4, 40, false, Image.FORMAT_RGBA8)
	for i in 4:
		var img := Image.create(46, 40, false, Image.FORMAT_RGBA8)
		var breath := 1 if i == 2 else 0
		_stamp(img, PACK, Vector2i(2, 14 + breath))
		for y in range(5, 36):
			_stamp(img, [STAFF[5] if y % 9 != 0 else STAFF[6]], Vector2i(32, 3 + y))
		_stamp(img, [".KKK"], Vector2i(32, 39))
		_stamp(img, STAFF, Vector2i(32, 3))
		_stamp(img, LANTERN, Vector2i(36 + [-1, 0, 1, 0][i], 7))
		_stamp(img, MAN, Vector2i(10, 15))
		if breath:
			_stamp(img, [MAN[1]], Vector2i(10, 16)) # The hat sinks over his brow
		_stamp(img, HAT, Vector2i(10, 2 + breath))
		strip.blit_rect(img, Rect2i(0, 0, 46, 40), Vector2i(i * 46, 0))
	strip.save_png(DIR + "master.png")


func _gem() -> void:
	var gem := Image.create(14, 14, false, Image.FORMAT_RGBA8)
	for y in 14:
		for x in 14:
			if GEM[y][x] != ".":
				gem.set_pixel(x, y, Color.html(GEM_COL[GEM[y][x]]))
	gem.resize(42, 42, Image.INTERPOLATE_NEAREST)
	gem.save_png(DIR + "life_gem.png")


func _box(p: Vector3, middle: Vector3, half: Vector3) -> float:
	var q := (p - middle).abs() - half
	return maxf(q.x, maxf(q.y, q.z)) if maxf(q.x, maxf(q.y, q.z)) < 0.0 else q.max(Vector3.ZERO).length()


func _nearer(best: float, d: float, mat: Mat) -> float:
	if d < best:
		_mat = mat
		return d
	return best


## Distance to the coffer; leaves what is there in _mat. x across, y up, z toward the viewer.
func _scene(p: Vector3) -> float:
	var x := absf(p.x) # Both halves are alike
	var side := Vector3(x, p.y, p.z)
	var rim := FEET + TALL
	var best := 1000.0
	# Box, hollow
	var box := _box(side, Vector3(0, FEET + TALL * 0.5, 0), Vector3(HALF - 1.5, TALL * 0.5, DEEP * 0.5 - 1.5))
	var hollow := _box(side, Vector3(0, FEET + TALL * 0.5 + 3.0, 0), Vector3(HALF - 4.0, TALL * 0.5 + 0.5, DEEP * 0.5 - 4.0))
	best = _nearer(best, maxf(box, -hollow), Mat.WOOD)
	# Iron: corner posts, two straps, foot and rim, all proud of the wood
	var iron := _box(side, Vector3(HALF - 2.0, FEET + TALL * 0.5, 0), Vector3(3.0, TALL * 0.5, DEEP * 0.5 - 0.2))
	iron = minf(iron, _box(side, Vector3(13.0, FEET + TALL * 0.5, 0), Vector3(1.9, TALL * 0.5, DEEP * 0.5 - 0.5)))
	iron = minf(iron, _box(side, Vector3(0, FEET + 1.2, 0), Vector3(HALF - 0.6, 1.4, DEEP * 0.5 - 0.4)))
	iron = minf(iron, _box(side, Vector3(0, rim - 1.3, 0), Vector3(HALF - 0.2, 1.5, DEEP * 0.5)))
	best = _nearer(best, maxf(iron, -hollow), Mat.IRON)
	# Claw feet
	best = _nearer(best, (side - Vector3(HALF - 2.5, 2.2, DEEP * 0.5 - 2.0)).length() - 3.6, Mat.IRON)
	# Ring handles
	var ring := p - Vector3(signf(p.x) * (HALF + 1.6), FEET + 9.0, 2.0)
	best = _nearer(best, Vector2(Vector2(ring.z, ring.y).length() - 4.0, ring.x).length() - 1.1, Mat.BRASS)
	# Lock plate on the box
	var plate := _box(side, Vector3(0, rim - 6.5, DEEP * 0.5), Vector3(5.6, 6.0, 1.5))
	plate = maxf(plate, (Vector2(p.x, p.y - rim + 5.5)).length() - 7.4)
	best = _nearer(best, plate, Mat.BRASS)
	if best > 0.0 and _mat == Mat.BRASS and p.z > DEEP * 0.5 and best < 0.4:
		var key := Vector2(p.x, p.y - (rim - 5.5))
		if key.length() < 1.7 or (absf(key.x) < 0.9 and key.y < 0.0 and key.y > -4.5):
			_mat = Mat.HOLE
	# The heap: coins and a few stones
	if _turn > 0.01:
		var lump := 1.1 * sin(p.x * 1.9 + p.z * 0.7) * sin(p.z * 1.6 - p.x * 0.5)
		var top := rim - 3.5 + 5.0 * (1.0 - (p.x / HALF) * (p.x / HALF)) - 0.025 * p.z * p.z + lump
		best = _nearer(best, maxf((p.y - top) * 0.6, _box(side, Vector3(0, rim, 0), Vector3(HALF - 4.0, 14.0, DEEP * 0.5 - 4.0))), Mat.HEAP)
		best = _nearer(best, (p - Vector3(-11, rim + 0.6, 6)).length() - 2.6, Mat.RUBY)
		best = _nearer(best, (p - Vector3(8, rim + 2.6, 2)).length() - 2.3, Mat.SAPPHIRE)
		best = _nearer(best, (p - Vector3(16, rim - 1.0, 7)).length() - 2.0, Mat.RUBY)
	# The lid, turned around its hinges at the back
	var h := Vector2(p.z + DEEP * 0.5, p.y - rim).rotated(-_turn)
	var l := Vector3(x, h.y, h.x)
	var arch := func(grow: float) -> float:
		return (Vector2((l.z - DEEP * 0.5) / (DEEP * 0.5 + grow), l.y / (ARCH + grow)).length() - 1.0) * (ARCH + grow)
	var shell := maxf(maxf(arch.call(-0.8), -arch.call(-3.5) if x < HALF - 4.0 else -100.0), maxf(-l.y, x - HALF + 1.5))
	best = _nearer(best, shell, Mat.WOOD)
	if best == shell and arch.call(-3.0) < 0.6 and x < HALF - 3.0:
		_mat = Mat.VELVET
	var straps := minf(absf(x - HALF + 2.0) - 3.0, absf(x - 13.0) - 1.9)
	var bands := maxf(maxf(arch.call(0.6), -arch.call(-3.0)), maxf(-l.y, straps))
	bands = minf(bands, maxf(maxf(arch.call(0.8), -arch.call(-3.0)), maxf(maxf(-l.y, l.y - 2.8), x - HALF + 0.2)))
	best = _nearer(best, bands, Mat.IRON)
	# Hasp over the lock
	best = _nearer(best, _box(l, Vector3(0, 1.0, DEEP + 1.4), Vector3(2.4, 2.6, 1.5)), Mat.BRASS)
	return best


func _coffer(turn: float) -> Image:
	_turn = turn
	var img := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var depth := {}
	var into := Vector3(0, -sin(PITCH), -cos(PITCH))
	var up := Vector3(0, cos(PITCH), -sin(PITCH))
	var light := Vector3(-0.45, 0.80, 0.52).normalized()
	for py in SIZE.y:
		for px in SIZE.x:
			# The front feet stand on the lowest line but two
			var from := Vector3(px - SIZE.x * 0.5 + 0.5, 0, DEEP * 0.5) + up * (SIZE.y - 3.5 - py) - into * 70.0
			var far := 20.0
			var hit := false
			for step in 60:
				var d := _scene(from + into * far)
				if d < 0.12:
					hit = true
					break
				far += d * 0.85
				if far > 130.0:
					break
			if not hit:
				continue
			var p := from + into * far
			var mat := _mat
			var n := Vector3(_scene(p + Vector3(0.3, 0, 0)) - _scene(p - Vector3(0.3, 0, 0)), _scene(p + Vector3(0, 0.3, 0)) - _scene(p - Vector3(0, 0.3, 0)), _scene(p + Vector3(0, 0, 0.3)) - _scene(p - Vector3(0, 0, 0.3))).normalized()
			var bright := 0.16 + 0.74 * maxf(0.0, n.dot(light)) + 0.12 * maxf(0.0, n.z)
			bright += _grain(mat, p, px, py)
			if mat == Mat.VELVET or (mat == Mat.WOOD and p.y < FEET + TALL and absf(p.z) < DEEP * 0.5 - 3.0):
				bright *= 0.8
			var ramp: Array = RAMPS[mat]
			img.set_pixel(px, py, Color.html(ramp[clampi(int(bright * 5.0), 0, 4)]))
			depth[Vector2i(px, py)] = far
	# Dark lines where one part stands in front of another, black around the whole
	var out := img.duplicate() as Image
	for y in SIZE.y:
		for x in SIZE.x:
			var here := Vector2i(x, y)
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if not depth.has(here):
					if depth.has(here + d):
						out.set_pixelv(here, Color.BLACK)
				elif depth.has(here + d) and depth[here] - depth[here + d] > 5.0:
					out.set_pixelv(here, img.get_pixelv(here).darkened(0.55))
	return out


## Boards, rivets and coins.
func _grain(mat: Mat, p: Vector3, px: int, py: int) -> float:
	var noise := float(hash(Vector2i(px * 3, py * 7)) % 100) / 100.0
	match mat:
		Mat.WOOD:
			var h := Vector2(p.z + DEEP * 0.5, p.y - FEET - TALL).rotated(-_turn)
			var board := p.y if p.y < FEET + TALL else atan2(h.y, h.x - DEEP * 0.5) * 14.0
			var in_board := fposmod(board, 5.0)
			return -0.32 if in_board < 1.0 else (0.07 if in_board > 3.8 else 0.0) + (-0.12 if noise > 0.86 else 0.0) + 0.05 * sin(p.x * 0.8 + floorf(board / 5.0) * 3.0)
		Mat.IRON:
			var x := absf(p.x)
			var on_strap := absf(x - 13.0) < 0.9 or absf(x - HALF + 2.0) < 0.9
			return 0.34 if on_strap and fposmod(p.y, 5.0) < 1.1 else -0.11 - (0.12 if noise > 0.93 else 0.0)
		Mat.HEAP:
			return noise * 0.45 - 0.27
	return 0.0
